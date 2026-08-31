# Quiet Grid

Quiet Grid is a minimal puzzle game for HarmonyOS NEXT. Its first game is a complete Sudoku experience with easy, medium, and hard difficulties.

## Features

- Huawei Account authorization or guest access
- Random Sudoku puzzles with a unique solution
- Timer, input validation, mistake feedback, and related-cell highlighting
- Completion animation and discard confirmation
- Portrait-only minimalist interface

## Build

The project targets HarmonyOS SDK 6.1.1(24). Install dependencies with the `ohpm` bundled with DevEco Studio, then build the `entry@default` module with Hvigor.

Account Kit requires an AGC application, a matching signing certificate fingerprint, and the correct Client ID. See [docs/account-kit-setup.md](docs/account-kit-setup.md). Guest mode remains fully functional without Account Kit configuration.

## License

See [LICENSE](LICENSE).