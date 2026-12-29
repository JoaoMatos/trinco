import OSLog

/// Notes for finding problems, readable with:
/// `log show --last 5m --style compact --predicate 'subsystem == "io.github.joaomatos.trinco"'`
///
/// Only what Trinco itself does. Never log a key code or anything else about what is typed.
let log = Logger(subsystem: "io.github.joaomatos.trinco", category: "app")
