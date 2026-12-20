/**
 * Runs Zod validation schemas against params, query, and body.
 * Attaches parsed outputs onto req.validated = { params, query, body }.
 * @param {{ params?: import('zod').ZodTypeAny, query?: import('zod').ZodTypeAny, body?: import('zod').ZodTypeAny }} schemas
 */
export function validate(schemas = {}) {
  return (req, _res, next) => {
    try {
      req.validated = {
        params: schemas.params ? schemas.params.parse(req.params) : req.params,
        query: schemas.query ? schemas.query.parse(req.query) : req.query,
        body: schemas.body ? schemas.body.parse(req.body) : req.body,
      };
      next();
    } catch (err) {
      next(err);
    }
  };
}
