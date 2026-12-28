// Run with node iphone/test.cjs. Simulate Scriptable's widget API.
const assert = require('node:assert/strict')
const source = require('node:fs').readFileSync(__dirname + '/DockDate.js', 'utf8')
const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor
const run = new AsyncFunction('Date', 'ListWidget', 'Color', 'Font', 'args', 'Script', 'config', source)

async function check(zone, instant, date, refresh, parameter = null) {
  process.env.TZ = zone
  class Clock extends Date {
    constructor(...args) { super(...(args.length ? args : [instant])) }
  }
  class Widget {
    setPadding() {}
    addSpacer() {}
    addText(value) {
      this.value = value
      return { centerAlignText() {} }
    }
    presentSmall() { this.preview = true }
  }
  let widget
  const Script = { setWidget(w) { widget = w }, complete() {} }
  await run(Clock, Widget, { black() {}, white() {} }, { boldSystemFont() {} },
    { widgetParameter: parameter }, Script, { runsInApp: !!parameter })
  assert.equal(widget.value, date)
  assert.equal(widget.refreshAfterDate.getTime(), Date.parse(refresh))
  assert.equal(widget.url, parameter ? 'https://calendar.google.com/' : 'googlecalendar://')
  assert.equal(!!widget.preview, !!parameter)
}

async function test() {
  await check('America/New_York', '2026-12-31T23:59-05:00', '31', '2027-01-01T00:00-05:00')
  await check('America/New_York', '2027-01-01T00:00-05:00', '1', '2027-01-01T01:00-05:00')
  await check('Asia/Tokyo', '2024-02-29T00:01+09:00', '29', '2024-02-29T01:01+09:00', ' Web ')
  await check('America/New_York', '2026-03-08T23:50-04:00', '8', '2026-03-09T00:00-04:00')
  await check('America/New_York', '2026-11-01T23:50-05:00', '1', '2026-11-02T00:00-05:00')
}
test().catch(error => { console.error(error); process.exitCode = 1 })
