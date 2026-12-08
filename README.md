# SimpleChess

A 2D chess game made with Godot 4 (GDScript).

- Full rules: legal moves, check/checkmate/stalemate, castling, en passant, promotion
- Two players (hotseat), online play with a room code, and play against a bot (Stockfish)
- Sandbox mode: edit the position, win-probability bar, best-move hint, arrows and marks
- Move list with undo, chess clocks, captured pieces, invite links
- Save/load, FEN and PGN export/import, post-game review (flags inaccuracies, mistakes, blunders)
- Touch friendly: all actions are reachable from the Tools button
- Runs in the browser (web export) and on desktop

## Build for the web

1. Install the Godot 4.7.2 web export templates.
2. Run `.\build_web.ps1`. It exports to `build\web` and copies the Stockfish.js files from `web\`.
3. Serve it locally: `python -m http.server 8000 --directory build\web`

## Credits & licenses

This game is free software, released under the GNU GPL v3 (see `LICENSE`).

- Chess engine: [Stockfish](https://stockfishchess.org), compiled to WebAssembly by
  [Stockfish.js](https://github.com/nmrugg/stockfish.js) (`web/stockfish-19-lite-single.*`). GPL-3.0.
- Made with [Godot Engine](https://godotengine.org), MIT License.
  © 2014-present Godot Engine contributors, © 2007-2014 Juan Linietsky, Ariel Manzur.
- Online play uses [PeerJS](https://peerjs.com), MIT License.
- Piece artwork: `Images/chess_pieces_sheet.png`.
