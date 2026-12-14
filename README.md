# perl-ts-mode.el - Major mode for Perl with Treesit, derived from CPerl-mode

[![GNU Emacs](https://img.shields.io/static/v1?logo=gnuemacs&logoColor=fafafa&label=Made%20for&message=GNU%20Emacs&color=7F5AB6&style=flat)](https://www.gnu.org/software/emacs/)

NOTE: It had been forked from [https://hg.sr.ht/~pranshu/perl-ts-mode](https://hg.sr.ht/~pranshu/perl-ts-mode).

## Setup for Emacs31

* Install grammar from:
    * [https://github.com/tree-sitter-perl/tree-sitter-perl](https://github.com/tree-sitter-perl/tree-sitter-perl)
    * [https://github.com/tree-sitter-perl/tree-sitter-pod](https://github.com/tree-sitter-perl/tree-sitter-pod)
* Add setup on your init.el, put below to run in load-time, or in `after-init-hook`
    ```elisp:init.el
    (add-to-list 'treesit-major-mode-remap-alist '(perl-mode . perl-ts-mode))
    (setopt treesit-enabled-modes
      ;; Put other treesit derived modes to use
      '(... perl-ts-mode))
    ```

## For further information

See also original readme on [https://hg.sr.ht/~pranshu/perl-ts-mode/browse/README.md](https://hg.sr.ht/~pranshu/perl-ts-mode/browse/README.md).
