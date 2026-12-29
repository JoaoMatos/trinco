import OSLog

/// Notes for finding problems, readable with:
/// `/usr/bin/log show --last 5m --style compact --predicate 'subsystem == "io.github.joaomatos.trinco"'`
///
/// Only what Trinco itself does, and which app turned on secure input. Never log a key code or anything else about what is typed.
let log = Logger(subsystem: "io.github.joaomatos.trinco", category: "app")
