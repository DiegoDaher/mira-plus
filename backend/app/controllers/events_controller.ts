import { inject } from '@adonisjs/core'
import type { HttpContext } from '@adonisjs/core/http'
import EventService from '#services/event_service'
import {
  createEventValidator,
  eventIdValidator,
  listEventsValidator,
  updateEventValidator,
} from '#validators/event'

/**
 * Public: index, show. Admin (auth + role): store, update, destroy.
 */
@inject()
export default class EventsController {
  constructor(private eventService: EventService) {}

  async index({ request }: HttpContext) {
    const filters = await request.validateUsing(listEventsValidator, { data: request.qs() })
    return this.eventService.list(filters)
  }

  async show({ request }: HttpContext) {
    const { params } = await request.validateUsing(eventIdValidator)
    return { data: await this.eventService.findOrFail(params.id) }
  }

  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(createEventValidator)
    return response.created({ data: await this.eventService.create(data) })
  }

  async update({ request }: HttpContext) {
    const { params } = await request.validateUsing(eventIdValidator)
    const data = await request.validateUsing(updateEventValidator)
    return { data: await this.eventService.update(params.id, data) }
  }

  async destroy({ request, response }: HttpContext) {
    const { params } = await request.validateUsing(eventIdValidator)
    await this.eventService.delete(params.id)
    return response.noContent()
  }
}
