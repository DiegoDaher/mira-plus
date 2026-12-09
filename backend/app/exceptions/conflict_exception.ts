import { Exception } from '@adonisjs/core/exceptions'

/**
 * 409: the request clashes with data that already exists
 * (a repeated favorite, a second review, a seat already taken…).
 */
export default class ConflictException extends Exception {
  static status = 409
  static code = 'E_CONFLICT'
}
