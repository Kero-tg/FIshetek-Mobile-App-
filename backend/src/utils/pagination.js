/**
 * Parses ?page & ?limit query params and clamps limit between 1 and 100.
 * @param {object} query
 */
export function parsePagination(query = {}) {
  const rawPage = Number.parseInt(query.page, 10);
  const rawLimit = Number.parseInt(query.limit, 10);
  const page = Number.isFinite(rawPage) && rawPage >= 1 ? rawPage : 1;
  const limit = Number.isFinite(rawLimit)
    ? Math.min(Math.max(rawLimit, 1), 100)
    : 20;
  const offset = (page - 1) * limit;
  return { page, limit, offset };
}

/**
 * Formats a paginated response matching { data, meta }.
 * @param {Array} data
 * @param {number} total
 * @param {number} page
 * @param {number} limit
 */
export function formatPaginated(data, total, page, limit) {
  return {
    data,
    meta: {
      page,
      limit,
      total,
      has_next: page * limit < total,
    },
  };
}
