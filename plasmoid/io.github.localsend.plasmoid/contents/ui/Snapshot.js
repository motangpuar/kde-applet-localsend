.pragma library

// The daemon snapshot fields the widget mirrors, with the value an absent field takes.
var FIELDS = ["daemon", "peers", "prompts", "sessions", "history", "favorites", "firewall"]

function emptyValue(key) {
    return key === "daemon" || key === "firewall" ? ({}) : []
}

/// Fields of `snapshot` whose JSON differs from `shown` (field name -> JSON text of the last
/// applied value). Records the new text in `shown` and returns {key: value} for the changed ones.
/// A list model rebuilds every visible row when its array is replaced, so the widget assigns only
/// what this returns. A field missing from `snapshot` counts as empty.
function changedFields(shown, snapshot) {
    var out = {}
    for (var i = 0; i < FIELDS.length; ++i) {
        var key = FIELDS[i]
        var value = snapshot[key] || emptyValue(key)
        var text = JSON.stringify(value)
        if (shown[key] !== text) {
            shown[key] = text
            out[key] = value
        }
    }
    return out
}
