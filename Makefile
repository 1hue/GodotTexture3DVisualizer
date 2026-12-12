ANNOTATE = xargs -r reuse annotate --copyright=1hue --license=MIT --template=compact
SHADERS = '*.gdshader' '*.gdshaderinc'

.PHONY: copyright

# Add missing SPDX headers, extend year range in files changed since last commit, check with REUSE
copyright:
	git ls-files -co --exclude-standard '*.gd' | $(ANNOTATE) --skip-existing --style=python
	git ls-files -co --exclude-standard $(SHADERS) | $(ANNOTATE) --skip-existing --style=cppsingle
	git diff --name-only --diff-filter=d HEAD -- '*.gd' | $(ANNOTATE) --merge-copyrights --style=python
	git diff --name-only --diff-filter=d HEAD -- $(SHADERS) | $(ANNOTATE) --merge-copyrights --style=cppsingle
	reuse lint
