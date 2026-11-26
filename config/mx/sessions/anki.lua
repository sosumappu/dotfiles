return {
	root = os.getenv 'HOME' .. '/code/personal/uni/anki',
	windows = {
		{
			label = 'editor',
			layout = {
				split = 'horizontal',
				ratio = 0.65,
				{ command = 'nvim', focus = true },
				{},
			},
		},
		{
			label = 'prep',
			layout = {
				split = 'vertical',
				ratio = 0.5,
				{
					cwd = 'prompts/.out',
				},
				{
					cwd = 'data',
				},
			},
		},
		{
			label = 'pipeline',
			layout = {},
		},
	},
}
