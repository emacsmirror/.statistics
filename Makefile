## Configuration
### Path

SITE_LISP        ?= ~/.config/emacs/lib/
EPKG_REPOSITORY  ?= ~/src/emacs/epkgs/
MELPA_REPOSITORY ?= ~/src/emacs/elpa/melpa/

### Lisp

BABEL = $(filter-out config.org misc.org versions.org, $(wildcard *.org))
HTML  = $(BABEL:.org=.html) versions.org

DEPS   = borg
DEPS  += closql
DEPS  += compat
DEPS  += cond-let
DEPS  += elx
DEPS  += emir
DEPS  += epkg/lisp
DEPS  += emacsql
DEPS  += ghub/lisp
DEPS  += llama
DEPS  += magit/lisp
DEPS  += org/lisp
DEPS  += package-build
DEPS  += transient/lisp
DEPS  += treepy
DEPS  += with-editor/lisp

LOAD_PATH ?= $(addprefix -L $(SITE_LISP),$(DEPS))

EMACS       ?= emacs
EMACS_ARGS  ?=
EMACS_Q_ARG ?= -Q
EMACS_BATCH ?= $(EMACS) $(EMACS_Q_ARG) --batch $(EMACS_ARGS) $(LOAD_PATH)

### Page

DOMAIN       = stats.emacsmirror.org
TARGET       = $(subst .,_,$(DOMAIN)):mirror

PORT        ?= 4201
SERVE_ARGS  ?= \#:port $(PORT)
HOOT_SERVE  ?= guix shell guile-next guile-hoot -- \
  guile -c '((@ (hoot web-server) serve) $(SERVE_ARGS))'

GUIX_ENV    ?= guix shell mercurial --
RCLONE      ?= rclone
RCLONE_ARGS ?= -v

## Usage

help:
	$(info make babel          -- Evaluate most code-blocks)
	$(info make babel-versions -- Evaluate code-blocks in versions.org)
	$(info make babel-all      -- Evaluate all code-blocks)
	$(info make html           -- Generate html)
	$(info make serve          -- Run local web server)
	$(info make publish        -- Publish html)
	$(info make clean          -- Remove html)
	@true

## Targets

babel:          $(BABEL)
babel-versions: versions.org
babel-all:      $(BABEL) versions.org misc.org # but not config.org
html:           $(HTML)

.FORCE:

%.org: .FORCE
	@echo "Updating $@..."
	@$(GUIX_ENV) $(EMACS_BATCH) $@ -l ".orgconfig.el" \
	--eval "(setq epkg-repository \"$(EPKG_REPOSITORY)\")" \
	--eval "(setq package-build-directory \"$(MELPA_REPOSITORY)\")" \
        --eval "(require 'package-build)" \
	--eval "(setq org-confirm-babel-evaluate nil)" \
	--funcall org-fold-show-all \
	--funcall org-babel-execute-buffer \
	--funcall save-buffer \
	2>&1 | (grep -v -e "((" || true)

%.html: .FORCE
	@echo "Generating $@..."
	@$(GUIX_ENV) $(EMACS_BATCH) $(subst html,org,$@) -l ".orgconfig.el" \
	--eval "(defun org-babel-check-evaluate (_) nil)" \
	--funcall org-html-export-to-html
	@rm -f $@~

serve:
	@$(HOOT_SERVE)

publish:
	@echo "Publishing to $(DOMAIN)..."
	$(RCLONE) sync --include "*.html" $(RCLONE_ARGS) . $(TARGET)

clean:
	@echo "Cleaning..."
	@rm -rf $(HTML) $(addsuffix ~,$(HTML))
