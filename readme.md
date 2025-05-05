# blink-cmp-latex

A latex source for [blink.cmp](https://github.com/Saghen/blink.cmp)

## Install

### lazy.nvim

```lua
return {
	"saghen/blink.cmp",
	dependencies = {
		"erooke/blink-cmp-latex",
	},

	opts = {
		sources = {
			default = {"latex"},

			providers = {
				latex = {
					name = "Latex",
					module = "blink-cmp-latex",
				},
			},
		},
	},
}
```

## Todo

- Allow inserting command instead of name
- async?
