rockspec_format = "3.0"
package = "hero-agency"
version = "dev-1"
source = { url = "git+https://github.com/TobyD02/hero-agency.git" }
dependencies = { "lua == 5.1" }
test_dependencies = { "busted == 2.3.0-1" }
build = { type = "builtin", modules = {} }
test = { type = "busted" }
