import app from '@adonisjs/core/services/app'
import { HttpContext, ExceptionHandler } from '@adonisjs/core/http'
import { errors as vineErrors } from '@vinejs/vine'
import { errors as authErrors } from '@adonisjs/auth'
import { errors as lucidErrors } from '@adonisjs/lucid'
import { errors as coreErrors } from '@adonisjs/core'
import ConflictException from '#exceptions/conflict_exception'

/**
 * Every error leaves the API with the same shape:
 *   { "message": string, "errors": Array<{ field?, rule?, message }> }
 */
export default class HttpExceptionHandler extends ExceptionHandler {
  protected debug = !app.inProduction

  async handle(error: unknown, ctx: HttpContext) {
    const { status, body } = this.toApiError(error)
    return ctx.response.status(status).send(body)
  }

  async report(error: unknown, ctx: HttpContext) {
    return super.report(error, ctx)
  }

  private toApiError(error: unknown): {
    status: number
    body: { message: string; errors: unknown[] }
  } {
    if (error instanceof vineErrors.E_VALIDATION_ERROR) {
      return {
        status: 422,
        body: { message: 'Los datos enviados no son válidos', errors: error.messages },
      }
    }
    if (error instanceof authErrors.E_UNAUTHORIZED_ACCESS) {
      return { status: 401, body: { message: 'No autenticado', errors: [] } }
    }
    if (error instanceof authErrors.E_INVALID_CREDENTIALS) {
      return { status: 401, body: { message: 'Credenciales inválidas', errors: [] } }
    }
    if (error instanceof lucidErrors.E_ROW_NOT_FOUND) {
      return { status: 404, body: { message: 'Recurso no encontrado', errors: [] } }
    }
    if (error instanceof coreErrors.E_ROUTE_NOT_FOUND) {
      return { status: 404, body: { message: 'Ruta no encontrada', errors: [] } }
    }
    if (error instanceof ConflictException) {
      return { status: 409, body: { message: error.message, errors: error.details } }
    }
    // Backstop for races the services cannot see coming: a unique index already holds the row.
    if ((error as { code?: string })?.code === 'ER_DUP_ENTRY') {
      return { status: 409, body: { message: 'El registro ya existe', errors: [] } }
    }

    const err = error as { status?: number; message?: string }
    const status = typeof err?.status === 'number' ? err.status : 500
    const message =
      status >= 500 && !this.debug
        ? 'Error interno del servidor'
        : (err?.message ?? 'Error interno del servidor')
    return { status, body: { message, errors: [] } }
  }
}
