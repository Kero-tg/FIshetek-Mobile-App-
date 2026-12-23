/**
 * Wraps an async Express route/controller handler and forwards rejections to next(err).
 * @param {Function} fn
 */
export function asyncHandler(fn) {
  return (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
}
