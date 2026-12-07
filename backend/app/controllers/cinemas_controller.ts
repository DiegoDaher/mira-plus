import type { HttpContext } from '@adonisjs/core/http'
import Cinema from '#models/cinema'

export default class CinemasController {
  async index(_ctx: HttpContext) {
    return { data: await Cinema.query().orderBy('city').orderBy('name') }
  }
}
