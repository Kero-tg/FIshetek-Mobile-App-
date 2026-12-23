const DEFAULT_TZ = 'Africa/Cairo';

/**
 * Validates an IANA timezone string, falling back to Africa/Cairo if invalid.
 * @param {string|null|undefined} timeZone
 */
export function normalizeTimezone(timeZone) {
  const candidate = timeZone || DEFAULT_TZ;
  try {
    Intl.DateTimeFormat('en-US', { timeZone: candidate });
    return candidate;
  } catch {
    return DEFAULT_TZ;
  }
}

/**
 * Returns YYYY-MM-DD in the given IANA timezone for a Date instant.
 * @param {Date} [date]
 * @param {string} [timeZone]
 */
export function getLocalDateString(date = new Date(), timeZone = DEFAULT_TZ) {
  const tz = normalizeTimezone(timeZone);
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: tz,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(date);
}

/**
 * Returns yesterday's YYYY-MM-DD relative to the given YYYY-MM-DD calendar date.
 * @param {string} localDateStr
 */
export function getPreviousDateString(localDateStr) {
  const [y, m, d] = localDateStr.split('-').map(Number);
  const utc = new Date(Date.UTC(y, m - 1, d));
  utc.setUTCDate(utc.getUTCDate() - 1);
  return utc.toISOString().slice(0, 10);
}

/**
 * Converts a local calendar date ("YYYY-MM-DD") and time ("HH:mm") in an IANA timezone into a UTC Date.
 * Uses iterative offset resolution so DST boundaries are handled accurately.
 * @param {string} localDateStr
 * @param {string} timeHHmm
 * @param {string} [timeZone]
 */
export function localDateTimeToUtc(localDateStr, timeHHmm, timeZone = DEFAULT_TZ) {
  const tz = normalizeTimezone(timeZone);
  const [year, month, day] = localDateStr.split('-').map(Number);
  const [hour, minute] = timeHHmm.split(':').map(Number);

  const naiveUtcMs = Date.UTC(year, month - 1, day, hour, minute, 0, 0);
  const getTzOffsetMs = (utcMs) => {
    const parts = new Intl.DateTimeFormat('en-US', {
      timeZone: tz,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      hour12: false,
    }).formatToParts(new Date(utcMs));
    const map = Object.fromEntries(parts.map((p) => [p.type, p.value]));
    const tzHour = map.hour === '24' ? 0 : Number(map.hour);
    const asUtc = Date.UTC(
      Number(map.year),
      Number(map.month) - 1,
      Number(map.day),
      tzHour,
      Number(map.minute),
      Number(map.second)
    );
    return asUtc - utcMs;
  };

  const firstGuess = naiveUtcMs - getTzOffsetMs(naiveUtcMs);
  const refined = naiveUtcMs - getTzOffsetMs(firstGuess);
  return new Date(refined);
}
