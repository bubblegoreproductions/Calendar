// Dock Date for Scriptable • Small Home Screen widget
// Set the widget parameter to "web" to use the browser instead.
const now = new Date()
const midnight = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1)
const widget = new ListWidget()
widget.backgroundColor = Color.black()
widget.setPadding(6, 6, 6, 6)
widget.addSpacer()
const day = widget.addText(String(now.getDate()))
day.font = Font.boldSystemFont(112)
day.textColor = Color.white()
day.lineLimit = 1
day.minimumScaleFactor = 0.6
day.centerAlignText()
widget.addSpacer()

widget.url = (args.widgetParameter || "").trim().toLowerCase() === "web"
  ? "https://calendar.google.com/"
  : "googlecalendar://"

// Ask for midnight in local time, even on a 23- or 25-hour day.
// Periodic checks also pick up changes to the phone's time zone.
widget.refreshAfterDate = new Date(Math.min(midnight.getTime(), now.getTime() + 3600000))
Script.setWidget(widget)
if (config.runsInApp) await widget.presentSmall()
Script.complete()
