# perl-ts-mode.el - Major mode for Perl with Treesit, derived from CPerl-mode

[![GNU Emacs](https://img.shields.io/static/v1?logo=gnuemacs&logoColor=fafafa&label=Made%20for&message=GNU%20Emacs&color=7F5AB6&style=flat)](https://www.gnu.org/software/emacs/)

NOTE: It had been forked from [https://hg.sr.ht/~pranshu/perl-ts-mode](https://hg.sr.ht/~pranshu/perl-ts-mode).

## Setup for Emacs31

* Install grammar from:
    * [https://github.com/tree-sitter-perl/tree-sitter-perl](https://github.com/tree-sitter-perl/tree-sitter-perl)
    * [https://github.com/tree-sitter-perl/tree-sitter-pod](https://github.com/tree-sitter-perl/tree-sitter-pod)
* Add setup on your init.el, put below to run in load-time, or in `after-init-hook`
    ```elisp:init.el
    (autoload 'perl-ts-mode "perl-ts-mode"
      "Major mode for editing Perl code using tree-sitter." t)

    (add-to-list 'treesit-major-mode-remap-alist '(perl-mode . perl-ts-mode))

    (setopt treesit-enabled-modes
      ;; Put other treesit derived modes to use
      '(... perl-ts-mode))
    ```

## Customize

It looks the following configuration variables derived from cperl-mode:
* `cperl-indent-level`
* `cperl-contiued-statement-offset`
* `cperl-close-paren-offset`

To change values, just cutomize them or setq in load-time or in `perl-ts-mode-hook` (not `cperl-mode-hook`).

### Example

```elisp:init.el
(defun cperl:common-setup ()
  (setq cperl-indent-level 4)
  (setq cperl-continued-statement-offset 4)
  (setq cperl-close-paren-offset -4)
  ;; Update some face attributes
  (set-face-attribute 'cperl-array-face nil
                      :foreground "dodgerblue3"
                      :background nil
                      :bold nil)
  (set-face-attribute 'cperl-hash-face nil
                      :foreground "red3"
                      :background nil
                      :bold nil
                      :italic nil)
  (set-face-foreground 'cperl-nonoverridable-face "cadetblue4")
  )

(add-hook 'perl-ts-mode-hook
  (lambda ()
    (cperl:common-setup)
    ))

;; The same config for original cperl-mode
(add-hook 'cperl-mode-hook
  (lambda ()
    (cperl:common-setup)
    ;; Not works in perl-ts-mode, but behaves as if set t
    (setq cperl-indent-parens-as-block t)
    ))
```

## For further information

See also original readme on [https://hg.sr.ht/~pranshu/perl-ts-mode/browse/README.md](https://hg.sr.ht/~pranshu/perl-ts-mode/browse/README.md).
