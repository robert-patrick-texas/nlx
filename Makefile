.PHONY: docs

# The builder is the one of vakr (github.com/robert-patrick-texas/vakr, tools/md2html), where its
# tests are. Copy its files again to update it, and change nothing here.
docs: ## the website, in _site/: a page for each Markdown file; stops at a broken link (needs uv)
	uv run tools/md2html/md2html.py . _site --title nlx --check \
		--release "$$(sed -nE 's/^NLX_VERSION=([0-9.]+).*/\1/p' nlx)" \
		--repo-url https://github.com/robert-patrick-texas/nlx
