// Small pure helpers, kept apart from index.js so they can be unit tested.

const cleanText = (v, max) => String(v ?? '').trim().slice(0, max);

const clampLevel = (v) => Math.min(3, Math.max(1, Number(v) || 2));

/** Returns a clean http(s) URL, or '' when the value is empty or unsafe. */
function cleanUrl(v) {
  let s = String(v ?? '').trim();
  if (!s) return '';
  if (!/^[a-z][a-z0-9+.-]*:\/\//i.test(s)) s = `https://${s}`;
  try {
    const u = new URL(s);
    return u.protocol === 'http:' || u.protocol === 'https:' ? u.toString() : '';
  } catch {
    return '';
  }
}

/** Cleans a list of skill names: trimmed, no empties, no duplicates, max 30. */
function cleanSkills(list) {
  if (!Array.isArray(list)) return [];
  const seen = new Set();
  const out = [];
  for (const item of list) {
    const s = cleanText(item, 40);
    const key = s.toLowerCase();
    if (s && !seen.has(key)) {
      seen.add(key);
      out.push(s);
    }
  }
  return out.slice(0, 30);
}

/** In-memory limiter: at most `max` requests per `windowMs` for each IP. */
function makeRateLimiter({ windowMs = 15 * 60 * 1000, max = 20 } = {}) {
  const hits = new Map();
  return function limit(req, res, next) {
    const now = Date.now();
    const key = req.ip || 'unknown';
    const entry = hits.get(key);
    if (!entry || now - entry.start > windowMs) {
      hits.set(key, { start: now, count: 1 });
      return next();
    }
    entry.count += 1;
    if (entry.count > max) {
      return res
        .status(429)
        .json({ error: 'Too many attempts. Try again in a few minutes.' });
    }
    next();
  };
}

module.exports = { cleanText, clampLevel, cleanUrl, cleanSkills, makeRateLimiter };
