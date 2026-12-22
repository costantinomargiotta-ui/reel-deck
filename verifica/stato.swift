import AppKit
// Stesso percorso dell'app: NSAppleScript dentro il processo.
func run(_ name: String, _ s: String) {
    var e: NSDictionary?
    let r = NSAppleScript(source: s)!.executeAndReturnError(&e)
    print("SONDA \(name): \(r.stringValue?.debugDescription ?? "nil") \(e.map { "\($0)" } ?? "")")
}
let m = "tell application id \"com.apple.Music\""
run("stato come testo", "\(m) to return player state as text")
run("stato è playing", "\(m)\nif player state is playing then return \"playing\"\nreturn \"altro\"\nend tell")
run("riga completa", "\(m)\nset t to current track\nreturn (name of t as text) & linefeed & (artist of t as text) & linefeed & (duration of t as text) & linefeed & (player position as text) & linefeed & (player state as text)\nend tell")
