import { Exception } from '@adonisjs/core/exceptions'

export interface ConflictDetail {
  field?: string
  rule?: string
  message: string
  meta?: Record<string, unknown>
}

/**
 * 409: the request clashes with data that already exists
 * (a repeated favorite, a second review, a seat already taken…).
 * `details` travel in the response's `errors[]` (e.g. which seats were taken).
 */
export default class ConflictException extends Exception {
  static status = 409
  static code = 'E_CONFLICT'

  constructor(
    message: string,
    public details: ConflictDetail[] = []
  ) {
    super(message)
  }
}
