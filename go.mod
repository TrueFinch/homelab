// Empty module: before the build, Homedroid's Go runtime runs
// `go mod download`, which fails without a go.mod. Nothing needs compiling:
// the archive holds a prebuilt Navidrome binary (Build command: true).
module navidrome-homedroid

go 1.21
