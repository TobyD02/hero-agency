# Hero Agency

A hero agency management and tactics game in Lua on [LÖVE](https://love2d.org/).
See `docs/DESIGN.md` for the game and `docs/ROADMAP.md` for what comes next.

## Requirements

| Tool | For |
| --- | --- |
| LÖVE 11.5 | Running the game. Download it from love2d.org (Homebrew has disabled its package). |
| LuaJIT and LuaRocks | Running tests |
| `lua-language-server` and `jq` | `scripts/check.sh` |
| `gh` | Opening pull requests |

## New machine setup (macOS)

1. Install LÖVE and put `love` on your `PATH`:

   ```sh
   export PATH="/Applications/love.app/Contents/MacOS:$PATH"  # add to ~/.zshrc
   ```

2. Install the tools:

   ```sh
   brew install luajit luarocks lua-language-server jq gh
   gh auth login
   ```

3. Fetch the type definitions used by the checker and editors:

   ```sh
   git clone https://github.com/LuaCATS/love2d.git ~/.local/share/love2d-library
   git clone https://github.com/LuaCATS/busted.git ~/.local/share/luacats-busted
   git clone https://github.com/LuaCATS/luassert.git ~/.local/share/luacats-luassert
   ```

4. In the project folder, install the test dependencies:

   ```sh
   luarocks --lua-version=5.1 --tree=lua_modules test --prepare
   ```

## Quickstart

```sh
love .                                               # run the game
luarocks --lua-version=5.1 --tree=lua_modules test   # run tests
scripts/check.sh                                     # check types, annotations and code rules
```

The game runs on LuaJIT, which follows Lua 5.1, so keep `--lua-version=5.1`.
Test dependencies are listed in `hero-agency-dev-1.rockspec` and installed into `lua_modules/`.
