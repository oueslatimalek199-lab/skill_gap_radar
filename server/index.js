const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const {
  cleanText,
  clampLevel,
  cleanUrl,
  cleanSkills,
  makeRateLimiter,
} = require('./helpers');

// Configuration (override with environment variables).
const PORT = process.env.PORT || 3000;
const MONGO_URI =
  process.env.MONGO_URI || 'mongodb://127.0.0.1:27017/skill_gap_radar';
const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret-change-me';
if (!process.env.JWT_SECRET) {
  console.warn('Warning: using the development JWT secret. Set JWT_SECRET in production.');
}

const app = express();
app.use(cors());
app.use(express.json({ limit: '100kb' }));

const EN = { locale: 'en', strength: 2 }; // case-insensitive comparisons
const owner = { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true };
const wrap = (fn) => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
const authLimiter = makeRateLimiter({ max: 20 });

// ---------- models ----------
const STATUSES = ['saved', 'applied', 'interview', 'offer', 'rejected'];

const User = mongoose.model(
  'User',
  new mongoose.Schema(
    {
      name: { type: String, required: true, trim: true },
      email: { type: String, required: true, unique: true, lowercase: true, trim: true },
      passwordHash: { type: String, required: true },
    },
    { timestamps: true }
  )
);
const Skill = mongoose.model(
  'Skill',
  new mongoose.Schema(
    {
      userId: owner,
      name: { type: String, required: true },
      level: { type: Number, min: 1, max: 3, default: 2 },
    },
    { timestamps: true }
  )
);
const Offer = mongoose.model(
  'Offer',
  new mongoose.Schema(
    {
      userId: owner,
      title: String,
      company: String,
      required: [String],
      url: { type: String, default: '' },
      status: { type: String, enum: STATUSES, default: 'saved' },
      appliedAt: Date,
    },
    { timestamps: true }
  )
);
const Snapshot = mongoose.model(
  'Snapshot',
  new mongoose.Schema({ userId: owner, score: Number }, { timestamps: true })
);

const sampleOffers = [
  { title: 'Data Analyst Intern', company: 'Company A', required: ['SQL', 'Power BI', 'Python', 'Git'] },
  { title: 'Flutter Developer', company: 'Company B', required: ['Flutter', 'Dart', 'Git', 'Docker'] },
  { title: 'Full Stack Developer', company: 'Company C', required: ['React', 'Node.js', 'Docker', 'Git'] },
  { title: 'BI Developer', company: 'Company D', required: ['SQL', 'Power BI', 'Python', 'Docker'] },
];

const sign = (user) => jwt.sign({ id: user._id }, JWT_SECRET, { expiresIn: '7d' });

// ---------- auth ----------
function auth(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ error: 'Login required' });
  try {
    req.userId = jwt.verify(token, JWT_SECRET).id;
    next();
  } catch {
    res.status(401).json({ error: 'Invalid or expired token' });
  }
}

app.post('/api/auth/register', authLimiter, wrap(async (req, res) => {
  const name = cleanText(req.body.name, 80);
  const email = cleanText(req.body.email, 120).toLowerCase();
  const password = String(req.body.password || '');

  if (name.length < 2) return res.status(400).json({ error: 'Enter your name' });
  if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return res.status(400).json({ error: 'Enter a valid email' });
  if (password.length < 8) return res.status(400).json({ error: 'Password needs at least 8 characters' });
  if (password.length > 72) return res.status(400).json({ error: 'Password is too long (72 characters max)' });
  if (await User.findOne({ email })) return res.status(409).json({ error: 'This email is already registered' });

  const user = await User.create({ name, email, passwordHash: await bcrypt.hash(password, 10) });
  await Offer.insertMany(sampleOffers.map((o) => ({ ...o, userId: user._id })));
  res.status(201).json({ token: sign(user), name: user.name, email: user.email });
}));

app.post('/api/auth/login', authLimiter, wrap(async (req, res) => {
  const email = cleanText(req.body.email, 120).toLowerCase();
  const password = String(req.body.password || '');
  const user = await User.findOne({ email });
  const ok = user && (await bcrypt.compare(password, user.passwordHash));
  if (!ok) return res.status(401).json({ error: 'Wrong email or password' });
  res.json({ token: sign(user), name: user.name, email: user.email });
}));

// ---------- skills ----------
app.get('/api/skills', auth, wrap(async (req, res) => {
  const skills = await Skill.find({ userId: req.userId }).sort({ createdAt: 1 });
  res.json(skills.map((s) => ({ name: s.name, level: s.level || 2 })));
}));

app.post('/api/skills', auth, wrap(async (req, res) => {
  const name = cleanText(req.body.name, 40);
  if (!name) return res.status(400).json({ error: 'name is required' });
  const level = clampLevel(req.body.level);
  const exists = await Skill.findOne({ userId: req.userId, name }).collation(EN);
  if (!exists) await Skill.create({ userId: req.userId, name, level });
  res.status(201).json({ name, level });
}));

app.put('/api/skills/:name', auth, wrap(async (req, res) => {
  const level = clampLevel(req.body.level);
  await Skill.updateOne({ userId: req.userId, name: req.params.name }, { level }).collation(EN);
  res.json({ ok: true, level });
}));

app.delete('/api/skills/:name', auth, wrap(async (req, res) => {
  await Skill.deleteOne({ userId: req.userId, name: req.params.name }).collation(EN);
  res.json({ ok: true });
}));

// ---------- offers ----------
const offerOut = (o) => ({
  id: String(o._id),
  title: o.title,
  company: o.company,
  required: o.required,
  url: o.url || '',
  status: o.status || 'saved',
  appliedAt: o.appliedAt || null,
});

app.get('/api/offers', auth, wrap(async (req, res) => {
  const offers = await Offer.find({ userId: req.userId }).sort({ createdAt: -1 });
  res.json(offers.map(offerOut));
}));

app.post('/api/offers', auth, wrap(async (req, res) => {
  const title = cleanText(req.body.title, 120);
  const company = cleanText(req.body.company, 120);
  const required = cleanSkills(req.body.required);
  if (!title || !Array.isArray(req.body.required)) {
    return res.status(400).json({ error: 'title and required[] are needed' });
  }
  const offer = await Offer.create({
    userId: req.userId,
    title,
    company,
    required,
    url: cleanUrl(req.body.url),
  });
  res.status(201).json(offerOut(offer));
}));

app.put('/api/offers/:id', auth, wrap(async (req, res) => {
  const status = String(req.body.status || '');
  if (!STATUSES.includes(status)) return res.status(400).json({ error: 'Invalid status' });
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid id' });

  const offer = await Offer.findOne({ _id: req.params.id, userId: req.userId });
  if (!offer) return res.status(404).json({ error: 'Offer not found' });

  offer.status = status;
  if (status === 'applied' && !offer.appliedAt) offer.appliedAt = new Date();
  await offer.save();
  res.json(offerOut(offer));
}));

app.delete('/api/offers/:id', auth, wrap(async (req, res) => {
  if (!mongoose.isValidObjectId(req.params.id)) return res.status(400).json({ error: 'Invalid id' });
  const result = await Offer.deleteOne({ _id: req.params.id, userId: req.userId });
  if (result.deletedCount === 0) return res.status(404).json({ error: 'Offer not found' });
  res.json({ ok: true });
}));

// ---------- score history ----------
app.get('/api/snapshots', auth, wrap(async (req, res) => {
  const rows = await Snapshot.find({ userId: req.userId }).sort({ createdAt: -1 }).limit(30);
  res.json(rows.reverse().map((r) => r.score));
}));

app.post('/api/snapshots', auth, wrap(async (req, res) => {
  const score = Number(req.body.score);
  if (Number.isNaN(score)) return res.status(400).json({ error: 'score is required' });
  await Snapshot.create({ userId: req.userId, score: Math.min(100, Math.max(0, score)) });
  res.status(201).json({ score });
}));

// ---------- errors + start ----------
app.use((req, res) => res.status(404).json({ error: 'Not found' }));

app.use((err, _req, res, _next) => {
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: 'Invalid JSON' });
  console.error(err);
  res.status(500).json({ error: 'Server error' });
});

mongoose
  .connect(MONGO_URI)
  .then(() => {
    console.log('MongoDB connected');
    app.listen(PORT, () => console.log(`API on http://localhost:${PORT}`));
  })
  .catch((e) => console.error('MongoDB error:', e.message));
