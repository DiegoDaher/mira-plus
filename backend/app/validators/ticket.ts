import vine from '@vinejs/vine'
import { SCAN_RESULTS } from '#models/ticket_scan'

/**
 * PLUS · boleto digital con QR.
 */
const id = () => vine.number().withoutDecimals().positive()

/**
 * POST /api/v1/admin/tickets/verify · POST /api/v1/admin/tickets/check-in
 * { token } (what the camera read) or { code } (typed by hand, e.g. "MP-7F3K2").
 * If both come, the token wins. The signature is checked in the service.
 */
export const ticketInputValidator = vine.compile(
  vine.object({
    token: vine.string().trim().minLength(10).maxLength(120).optional().requiredIfMissing('code'),
    code: vine
      .string()
      .trim()
      .toUpperCase()
      .regex(/^MP-[A-Z0-9]{5}$/)
      .optional()
      .requiredIfMissing('token'),
  })
)

/**
 * GET /api/v1/admin/ticket-scans?showtimeId=&result=&date=&page=&perPage=
 */
export const listScansValidator = vine.compile(
  vine.object({
    showtimeId: id().optional(),
    result: vine.enum(SCAN_RESULTS).optional(),
    date: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
    page: vine.number().withoutDecimals().min(1).optional(),
    perPage: vine.number().withoutDecimals().range([1, 100]).optional(),
  })
)

/**
 * GET /api/v1/admin/tickets/attendance?date=YYYY-MM-DD (local day; today by default)
 */
export const attendanceValidator = vine.compile(
  vine.object({
    date: vine.date({ formats: ['YYYY-MM-DD'] }).optional(),
  })
)
