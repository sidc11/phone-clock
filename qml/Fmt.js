.pragma library

// Formatting helpers. Days are 0 = Monday ... 6 = Sunday.

var DAY_SHORT = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
var DAY_LETTER = ["M", "T", "W", "T", "F", "S", "S"]
var MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

function pad(n) { return (n < 10 ? "0" : "") + n }

// {main: "7:05", suffix: "AM"} or {main: "07:05", suffix: ""}
function parts(h, m, fmt) {
    if (fmt === "12h")
        return { main: ((h % 12) || 12) + ":" + pad(m), suffix: h < 12 ? "AM" : "PM" }
    return { main: pad(h) + ":" + pad(m), suffix: "" }
}

function time(h, m, fmt) {
    var p = parts(h, m, fmt)
    return p.suffix ? p.main + " " + p.suffix : p.main
}

function weekday(date) { return (date.getDay() + 6) % 7 }

function list(days) {
    var out = []
    for (var i = 0; i < days.length; i++) out.push(Number(days[i]))
    return out.sort()
}

function nextTime(h, m, days, now) {
    days = list(days)
    for (var off = 0; off < 8; off++) {
        var d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + off, h, m, 0, 0)
        if (d > now && (days.length === 0 || days.indexOf(weekday(d)) >= 0))
            return d
    }
    return null
}

function sameDay(a, b) {
    return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
}

function repeatText(days) {
    days = list(days)
    if (days.length === 0) return ""
    if (days.length === 7) return "Every day"
    if (days.join() === "0,1,2,3,4") return "Weekdays"
    if (days.join() === "5,6") return "Weekends"
    return days.map(function (d) { return DAY_SHORT[d] }).join(", ")
}

// What the alarm card shows under the time.
function summary(h, m, days, on, now) {
    var r = repeatText(days)
    if (r) return r
    if (!on) return "Not scheduled"
    var n = nextTime(h, m, days, now)
    return n && sameDay(n, now) ? "Today" : "Tomorrow"
}

function plural(n, word) { return n + " " + word + (n === 1 ? "" : "s") }

// "7 hours and 15 minutes"
function until(ms) {
    var mins = Math.max(1, Math.ceil(ms / 60000))
    var d = Math.floor(mins / 1440), h = Math.floor((mins % 1440) / 60), m = mins % 60
    var out = []
    if (d) out.push(plural(d, "day"))
    if (h) out.push(plural(h, "hour"))
    if (m && !d) out.push(plural(m, "minute"))
    return out.join(" and ")
}

// Timer display: "1:05:09", "5:09"
function hms(ms) {
    var s = Math.ceil(ms / 1000)
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60
    return h ? h + ":" + pad(m) + ":" + pad(sec) : m + ":" + pad(sec)
}

// Stopwatch display: {main: "01:23", cs: "45"}
function stopwatch(ms) {
    var cs = Math.floor(ms / 10) % 100
    var s = Math.floor(ms / 1000)
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60
    return { main: (h ? h + ":" : "") + pad(m) + ":" + pad(sec), cs: pad(cs) }
}
