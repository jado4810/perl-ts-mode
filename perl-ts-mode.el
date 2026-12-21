;;; perl-ts-mode.el --- Another Major mode for Perl -*- lexical-binding: t; -*-

;; Copyright (C) 2025 Pranshu Sharma
;; Copyright (C) 2026 Shun-ichi Tahara

;; Author: Pranshu Sharma <pranshu@bauherren.ovh>
;;         Shun-ichi Tahara <jado@flowernet.gr.jp>
;; Created: 2025, Jan
;; Keywords: languages, Perl
;; Package-Requires: ((emacs "30.1"))
;; Version: 1.1.0+p1
;; URL: https://github.com/jado4810/perl-ts-mode

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation; either version 2, or (at your option)
;; any later version.

;; GNU Emacs is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with GNU Emacs; see the file COPYING.  If not, write to the
;; Free Software Foundation, Inc., 59 Temple Place - Suite 330,
;; Boston, MA 02111-1307, USA.

;;; Commentary:

;; Major mode for editing perl

;; Uses grammer at:
;; https://github.com/tree-sitter-perl/tree-sitter-perl branch: release
;; https://github.com/tree-sitter-perl/tree-sitter-pod branch: release

(require 'cperl-mode)
(require 'treesit)

;;; Code:

(defvar treesit-primary-parser)

(defgroup perl-ts nil
  "Major mode for editing Perl."
  :group 'languages
  :prefix "perl-ts-")

(defcustom perl-ts-highlight-verbatim t
  "Use font lock inside the verbatim.
Note that `perl-ts-mode' need to be reloaded after changing this value."
  :type 'boolean)

(defcustom perl-ts-font-lock-level 4
  "Decoration level to be used by `perl-ts-mode'.
See also `treesit-font-lock-level' for more details."
  :type '(choice (const :tag "Minimal Highlighting" 1)
                 (const :tag "Low Highlighting" 2)
                 (const :tag "High Highlighting" 3)
                 (const :tag "Maximum Highlighting" 4)))

(defvar perl-ts-mode-syntax-table
  (eval-when-compile
    (let ((table (make-syntax-table))
          (syntax-list
           '(("." ?/ ?* ?+ ?- ?= ?% ?< ?> ?&)
             ("\\"  ?$ ?\\)
             ("\"" ?' ?`)
             ("." ?|)
             ("<" ?#)
             (">" ?\n)
             ("_" ?:))))
      ;; The defaults are mostly fine
      (dolist (ls syntax-list table)
        (dolist (char (cdr ls))
          (modify-syntax-entry char (car ls) table)))))
  "Syntax table used in `perl-ts-mode'.")

;; Highlighting

(defconst perl-ts--main-keywords
  ["do" "else" "elsif" "field" "for" "foreach" "if" "local" "my" "our" "return"
   "unless" "while"]
  "Primary keywords for `perl-ts-mode'.")

(defconst perl-ts--special-operators
  ["and" "cmp" "eq" "ge" "gt" "isa" "le" "lt" "ne" "or" "x"]
  "Special operators for `perl-ts-mode'.")

(defconst perl-ts--nonoverridable-keyword-regexp
  (concat
   "\\`"
   (regexp-opt
    '("break" "catch" "chomp" "chop" "default" "defined" "delete" "each" "eval"
      "evalbytes" "exists" "finally" "format" "given" "keys" "last" "next" "no"
      "pop" "pos" "print" "printf" "prototype" "say" "splice" "split" "state"
      "study" "tie" "tied" "try" "unshift" "untie" "when")
    t)
   "\\'")
  "Regexp that matches non-overridable keywords for `perl-ts-mode'.")

(defconst perl-ts--builtin-function-regexp
  (concat
   "\\`"
   (regexp-opt
    '("accept" "atan2" "bind" "binmode" "bless" "chmod" "chown" "chr" "cmp"
      "connect" "continue" "crypt" "dbmopen" "dump" "endgrent" "endhostent"
      "endnetent" "endprotoent" "endpwent" "endservent" "eof" "exec" "fcntl"
      "flock" "fork" "formline" "getgrent" "gethostbyaddr" "gethostbyname"
      "gethostent" "getlogin" "getnetbyaddr" "getnetent" "getppid" "getpriority"
      "getprotobyname" "getprotobynumber" "getprotoent" "getpwent" "getpwnam"
      "getservbyname" "getservbyport" "getservent" "getsockname" "getsockopt"
      "glob" "gt" "index" "ioctl" "join" "kill" "lcfirst" "link" "listen"
      "mkdir" "msgctl" "msgget" "msgrcv" "msgsnd" "not" "open" "opendir" "pack"
      "pipe" "push" "read" "readdir" "recv" "rename" "reverse" "rindex" "seek"
      "seekdir" "select" "semctl" "semget" "semop" "send" "setgrent"
      "sethostent" "setnetent" "setpgrp" "setpriority" "setprotoent" "setpwent"
      "setservent" "setsockopt" "shmctl" "shmget" "shmread" "shmwrite"
      "shutdown" "socket" "socketpair" "sprintf" "substr" "symlink" "syscall"
      "sysopen" "sysread" "sysseek" "system" "syswrite" "tell" "time" "times"
      "truncate" "unlink" "unpack" "utime" "values" "vec" "wait" "waitpid"
      "wantarray" "warn")
    t)
   "\\'")
  "Regexp that matches other builtin functions for `perl-ts-mode'.")

(defun perl-ts--fontify-function (node &rest _)
  "Fontify Perl function name at NODE."
  (let ((node-text (treesit-node-text node)))
    (cond
     ((string-match perl-ts--nonoverridable-keyword-regexp node-text)
      (and node
           (put-text-property (treesit-node-start node)
                              (treesit-node-end node)
                              'face 'cperl-nonoverridable-face)))
     ((string-match perl-ts--builtin-function-regexp node-text)
      (and node
           (put-text-property (treesit-node-start node)
                              (treesit-node-end node)
                              'face 'font-lock-type-face))))))

(defun perl-ts--fontify-regex (node &rest _)
  "Fontify regex at NODE."
  (let ((start (treesit-node-start node))
        (end (treesit-node-end node)))
    ;; To do this most efficiantly, we will go char by char
    (save-excursion
      (goto-char start)
      (while (< (point) end)
        ;; `thing-at-point' doesn't accept char argument
        ;; We need 1 char lookahead
        (put-text-property
         (point)
         (1+ (point))
         'face
         (pcase (car (string-to-list
                      (buffer-substring-no-properties (point) (+ 1 (point)))))
           ((or ?\[ ?\] ?^ ?$) 'font-lock-function-name-face)
           ((or ?\( ?\)) 'font-lock-keyword-face)
           ((or ?* ?\\ ?+) 'font-lock-builtin-face)
           (_ 'font-lock-regexp-face)))
        (forward-char 1)))))

(defun perl-ts--fontify-pod (node &rest _)
  "Fontyfy pod contents at NODE."
  (seq-let (letter content)
      (treesit-node-children node t)
    (put-text-property (treesit-node-start letter)
                       (treesit-node-end letter)
                       'face
                       'font-lock-doc-markup-face)
    (when-let*
        ((prop (pcase (string-to-char (treesit-node-text letter))
                 (?B 'bold)
                 (?I 'italic)
                 (?L 'link)
                 ;; We could do code injection for "C"
                 ((or ?F ?C) 'default)
                 (_ nil))))
      (put-text-property (treesit-node-start content)
                         (treesit-node-end content)
                         'face
                         prop))))

(defvar perl-ts--font-lock-feature-list
  '((keywords comment string class pod)
    (declaration core-functions number attributes)
    (heredoc variable container array-deref interpolated
     regex-highlighting pod-markup)
    (special-functions))
  "Feature tags used in `perl-ts-font-lock-rules'.")

(defun perl-ts--font-lock-rules ()
  "Returns font-lock rules for `perl-ts-mode'."
  (treesit-font-lock-rules
   :language 'perl
   :feature 'keywords
   ;; We will leave globs out from here as they aren't supported
   ;; properly here.
   `((use_statement "use" @font-lock-keyword-face
                    :anchor (_) @font-lock-function-name-face)
     (require_expression "require" @font-lock-keyword-face
                         :anchor (_) @font-lock-function-name-face)
     (phaser_statement phase: _ @font-lock-keyword-face)
     (package_statement "package" @font-lock-keyword-face
                        :anchor (_) @font-lock-function-name-face)
     ;; Undefs are handeled weirdly by the grammer.
     (undef_expression "undef" @cperl-nonoverridable-face)
     ,perl-ts--main-keywords @font-lock-keyword-face
     ,perl-ts--special-operators @font-lock-type-face
     (prototype) @font-lock-string-face)
   :language 'perl
   :feature 'core-functions
   '((func1op_call_expression function: _ @font-lock-type-face)
     ["sort" "grep" "map"] @cperl-nonoverridable-face
     (goto_expression (bareword) @font-lock-constant-face)
     (subroutine_declaration_statement
      "sub" @font-lock-keyword-face
      name: (_) @font-lock-function-name-face))
   :language 'perl
   :feature 'special-functions
   '((function) @perl-ts--fontify-function
     (bareword) @perl-ts--fontify-function)
   :language 'perl
   :feature 'comment
   '((comment) @font-lock-comment-face)
   :language 'perl
   :feature 'string
   '((heredoc_content) @font-lock-string-face
     "'" @font-lock-constant-face
     (string_content) @font-lock-string-face
     (autoquoted_bareword) @font-lock-string-face)
   :language 'perl
   :feature 'declaration
   '((variable_declaration (scalar) @font-lock-variable-name-face)
     (signature (mandatory_parameter (scalar) @font-lock-variable-name-face))
     (signature (slurpy_parameter (array) @cperl-array-face))
     (signature (slurpy_parameter (hash) @cperl-hash-face))
     (signature (optional_parameter (scalar) @font-lock-variable-name-face))
     (localization_expression (scalar) @font-lock-variable-name-face))
   :language 'perl
   :feature 'variable
   '((scalar) @font-lock-variable-name-face
     (array) @cperl-array-face
     (hash) @cperl-hash-face)
   :language 'perl
   :feature 'container
   :override 'keep
   '((arraylen) @cperl-array-face
     (hash_element_expression (container_variable) @cperl-hash-face)
     (array_element_expression (container_variable) @cperl-array-face)
     (hash_element_expression hash: (_) @cperl-hash-face)
     (slice_expression array: (slice_container_variable) @cperl-array-face)
     (slice_expression hash: (slice_container_variable) @cperl-hash-face)
     (arraylen) @cperl-array-face)
   :language 'perl
   :feature 'array-deref
   :override t
   '((array (varname (block)) @cperl-array-face))
   :language 'perl
   :feature 'interpolated
   :override t
   '((string_content (scalar) @font-lock-variable-name-face
                     (array) @cperl-array-face))
   :language 'perl
   :feature 'heredoc
   :override t
   '([(heredoc_token) (heredoc_end)] @font-lock-constant-face)
   :language 'perl
   :feature 'number
   '((number) @font-lock-number-face)
   :language 'perl
   :feature 'regex-highlighting
   '((regexp_content) @perl-ts--fontify-regex
     (substitution_regexp
      "s" @cperl-nonoverridable-face)
     [(match_regexp_modifiers)
      (substitution_regexp_modifiers)
      (transliteration_modifiers)]
     @cperl-nonoverridable-face
     (match_regexp "m" @cperl-nonoverridable-face)
     (transliteration_expression
      ["y" "tr"] @cperl-nonoverridable-face)
     ["qw" "qq" "q"] @cperl-nonoverridable-face)
   :language 'perl
   :feature 'attributes
   '((attribute_name) @font-lock-constant-face
     (attribute_value) @font-lock-string-face)
   ;; "Treesit font lock setting for perl."
   :language 'perl
   :feature 'class
   '((class_statement "class" @font-lock-keyword-face
                      name: (_) @font-lock-function-name-face)
     (method_declaration_statement
      "method" @font-lock-keyword-face
      name: (_) @font-lock-function-name-face)
     (class_phaser_statement
      phase: _ @font-lock-keyword-face))
   :language 'pod
   :feature 'pod
   '((command_paragraph
      (command) @font-lock-doc-markup-face)
     (command_paragraph
      (content) @font-lock-variable-name-face)
     (cut_paragraph) @font-lock-doc-markup-face
     ((plain_paragraph) @font-lock-doc-face))
   :language 'pod
   :feature 'pod
   '((interior_sequence) @perl-ts--fontify-pod)))

;; Indentation

(defconst perl-ts--list-block-types
  '("list_expression" "anonymous_hash_expression" "variable_declaration"
    "stub_expression" "parenthesized_expression")
  "Node types for blocked list.")

;; lazy evaluation to derive indent params from cperl-mode
(defun perl-ts--indent-rules ()
  "Returns indent rules for `perl-ts-mode'."
  `((perl
     ((parent-is "source_file") column-0 0)

     ((node-is "}") standalone-parent 0)

     ;; We want indenting like:
     ;;
     ;; my ($a, $b,
     ;;     $c, $d) = @_
     ;;
     ;; my @a = (1, 2,
     ;;          3, 4);
     ;;
     ;; func(1, 2,
     ;;      3, 4);
     ;;
     ;; And if cperl-indent-parens-as-block non-nil:
     ;;
     ;; my (
     ;;   $a, $b
     ;;   $c, $d
     ;; ) = @_;
     ;;
     ;; my @a = (
     ;;   1, 2,
     ;;   3, 4
     ;; );
     ;;
     ;; func(
     ;;   1, 2,
     ;;   3, 4
     ;; );
     ;;
     ;; Otherwise:
     ;;
     ;; my (
     ;;     $a, $b
     ;;     $c, $d
     ;;    ) = @_;
     ;;
     ;; my @a = (
     ;;          1, 2,
     ;;          3, 4
     ;;         );
     ;;
     ;; func(
     ;;      1, 2,
     ;;      3, 4
     ;;     );

     ((lambda (node _ _)
        (and cperl-indent-parens-as-block
             (string= (treesit-node-type node) ")")))
      standalone-parent 0)

     ((lambda (node _ _)
        (and (not cperl-indent-parens-as-block)
             (string= (treesit-node-type node) ")")))
      parent
      (lambda (_ _ _) (1+ cperl-close-paren-offset)))

     ((lambda (node parent _)
        (and (member (treesit-node-type parent) perl-ts--list-block-types)
             (treesit-node-prev-sibling node t)))
      prev-sibling 0)

     ((lambda (_ parent _)
        (and cperl-indent-parens-as-block
             (member (treesit-node-type parent) perl-ts--list-block-types)))
      standalone-parent
      (lambda (_ _ _) cperl-indent-level))

     ((lambda (_ parent _)
        (and (not cperl-indent-parens-as-block)
             (member (treesit-node-type parent) perl-ts--list-block-types)))
      parent 1)

     ;; Don't indent.
     ((parent-is "heredoc_content\\|string_content")
      (lambda (_ _ bol) bol) 0)

     ((node-is "'\\|\"") column-0 0)

     ((parent-is "block") standalone-parent
      (lambda (_ _ _) cperl-indent-level))

     ((parent-is "binary_expression") standalone-parent
      (lambda (_ _ _) cperl-indent-level))

     (catch-all parent
      (lambda (_ _ _) cperl-continued-statement-offset)))))

;; Other properties

(defun perl-ts--language-at-point (point)
  "Returns treesit language tag at POINT."
  (if (string= (treesit-node-type (treesit-node-at point 'perl)) "pod")
      'pod 'perl))

(defun perl-ts--imenu-create-index ()
  "Returns imenu index for `perl-ts-mode'."
  (let* ((main "(main)")
         mainn
         (mainp (treesit-node-parent (treesit-node-at 1))))
    ;; `n' is either a package or function name
    (save-excursion
      (seq-filter
       #'identity
       (append
        (mapcar
         (pcase-lambda (`(,name . ,node))
           (if (eq 'package name)
               (prog1 nil
                 (setq main (treesit-node-text node t))
                 (setq mainn (treesit-node-parent node))
                 (setq mainp (treesit-node-parent mainn)))
             (let ((parent (treesit-node-parent
                            (treesit-node-parent node))))
               (when (or (equal mainp parent)
                         (equal mainn (treesit-node-parent
                                       parent)))
                 ;; Must not be a lexical funciton
                 (cons (concat main "::" (treesit-node-text node))
                       (progn (goto-char (treesit-node-start node))
                              (point-marker)))))))
         (treesit-query-capture
          treesit-primary-parser
          '((package_statement name: (_) @package)
            (subroutine_declaration_statement
             name: (_) @name))))
        (apply #'append
               (mapcar
                (lambda (class_node)
                  (let ((cname (treesit-node-text
                                (treesit-node-child-by-field-name
                                 (cdr class_node) "name")
                                t)))
                    (mapcar
                     (lambda (node)
                       (cons
                        (concat cname "::"
                                (treesit-node-text (cdr node)))
                        (progn
                          (goto-char
                           (treesit-node-start (cdr node)))
                          (point-marker))))
                     (treesit-query-capture
                      (cdr class_node)
                      '((subroutine_declaration_statement
                         name: (_) @sub_name)
                        (method_declaration_statement
                         name: (_) @method_name))))))
                (treesit-query-capture treesit-primary-parser
                                       '((class_statement) @class)))))))))

(defvar perl-ts--thing-settings
  `((perl
     (comment "comment")
     (sentence "expression_statement")
     ;; IMO this way it's way more intutive that an bigger
     ;; operator is a sexp, while the small pluses should not be
     (sexp (lambda (node)
             (let ((type (treesit-node-type node)))
               (not
                (or
                 ;; Expression statements are technically sexps, but this really
                 ;; makes navigation annoying.  Plus sentence commands already
                 ;; exist to work on these statements.
                 (string-match (regexp-opt
                                (cons "expression_statement"
                                      (split-string "[{(;)}]" "" t)))
                               type
                               0 t)
                 (string= "expression_statement"
                          (treesit-node-type (treesit-node-parent node)))
                 (and (string= "operator" (treesit-node-field-name node))
                      (= 1 (length (treesit-node-text node t)))))))))
     (string (or "string_content"
                 "heredoc_content"))
     (text (or "comment"
               "string_content"
               "heredoc_content"
               "pod")))
    (pod
     (sentence "command_paragraph")
     (sexp ".*")
     (text "plain_paragraph")))
  "Treesit thing settings for `perl-ts-mode'.")

(defun perl-ts--function-name (node)
  "Returns treesit-node for function name at NODE."
  (while (and
          node
          (not (string= "subroutine_declaration_statement"
                        (treesit-node-type node))))
    (setq node (treesit-node-parent node)))
  (and node
       (treesit-node-text (treesit-node-child-by-field-name node "name") t)))

(defun perl-ts--forward-sentence (arg)
  "Move forward to next end of sentence.
See `forward-sentence' for more details.

This function is wrapper around `treesit-forward-sentence'
which works with `perl-ts-mode'."
  (if (> arg 0)
      (dotimes (_ arg)
        (treesit-forward-sentence 1)
        (while-let
            ((char (buffer-substring-no-properties (point) (+ (point) 1)))
             ((member char '(" " "\t" ";"))))
          (forward-char 1)))
    (treesit-forward-sentence arg)))

(defun perl-ts--outline-acceptable (node)
  "Returns non-nil when comment NODE starts with multiple hashes."
  (let ((gp (treesit-node-parent (treesit-node-parent node))))
    (and (or (not gp)
             (member (treesit-node-type gp)
                     '("class_statement" "package_statement")))
         (if (string= (treesit-node-type node) "comment")
             (string= "###" (substring (treesit-node-text node t) 0 3))
           t))))

(defun perl-ts--outline-level ()
  "Returns outline level at point.

Assume to be used in `perl-ts-mode'."
  (let ((node (treesit-node-at (point) treesit-primary-parser)))
    (pcase (treesit-node-type node)
      ;; pod comment
      ("package" 1)
      ("class" 2)
      ("comment"
       (string-match "^\\(#+\\)" (treesit-node-text node))
       (match-end 1))
      ("sub" 4)
      ("method" 4)
      ("pod" 2)
      (_ 1))))

;; Keymap

(defvar-keymap perl-ts-mode-map
  :doc "Keymap for `perl-ts-mode'.
All commands are derived from `cperl-mode'."
  "C-c C-a" 'cperl-toggle-auto-newline
  "C-c C-k" 'cperl-toggle-abbrev
  ;; Doesn't work for some reason
  ;; "C-c C-t" 'cperl-invert-if-unless
  "C-c C-b" 'cperl-find-bad-style
  "C-c C-p" 'cperl-pod-spell
  "C-c C-d" 'cperl-here-doc-spell
  "C-c C-n" 'cperl-narrow-to-here-doc
  "C-c C-h p" 'cperl-perldoc
  "C-c C-h P" 'cperl-perldoc-at-point)

;;;###autoload
(define-derived-mode perl-ts-mode prog-mode "Perl"
  "Major mode for editing perl, powered by tree-sitter."
  :group 'perl-ts
  :abbrev-table cperl-mode-abbrev-table
  :syntax-table perl-ts-mode-syntax-table

  (unless (and (treesit-ready-p 'perl)
               (treesit-ready-p 'pod))
    (error "Grammer for perl or pod is not available"))

  (setq-local treesit-primary-parser (treesit-parser-create 'perl))
  (treesit-parser-create 'pod)

  (setq-local comment-start "#")
  (setq-local font-lock-defaults nil)
  (setq-local treesit-font-lock-level perl-ts-font-lock-level)
  (setq-local treesit-font-lock-feature-list perl-ts--font-lock-feature-list)
  (setq-local treesit-font-lock-settings (perl-ts--font-lock-rules))

  (setq-local treesit-simple-indent-rules (perl-ts--indent-rules))

  (setq-local cperl-electric-keywords t)
  (setq-local electric-pair-pairs
              '((?\" . ?\") (?\' . ?\') (?\" . ?\")
                (?\[ . ?\]) (?\{ . ?\}) (?\( . ?\))))
  (setq-local treesit-language-at-point-function #'perl-ts--language-at-point)

  ;; We can't use treesit interface of imenu because of package class system of
  ;; Perl is hard to tell which class function is in.
  (setq-local imenu-create-index-function #'perl-ts--imenu-create-index)

  (setq-local treesit-defun-type-regexp
              "subroutine_declaration_statement\\|method_declaration_statement")
  (setq-local treesit-thing-settings perl-ts--thing-settings)
  (setq-local treesit-defun-name-function #'perl-ts--function-name)
  (setq-local forward-sentence-function #'perl-ts--forward-sentence)
  (setq-local treesit-outline-predicate
              (cons
               (concat "\\`"
                       (regexp-opt '("class_statement"
                                     "method_declaration_statement"
                                     "subroutine_declaration_statement"
                                     "package_statement"
                                     "pod"
                                     "comment")
                                   t)
                       "\\'")
               #'perl-ts--outline-acceptable))
  (setq-local outline-level #'perl-ts--outline-level)
  (let ((args '(:host perl
                      :embed perl
                      :local t
                      ((substitution_regexp
                        (replacement) @cap
                        (substitution_regexp_modifiers) @_mod
                        (:match ".*e.*" @_mod)))
                      :embed pod
                      :host perl
                      ((pod) @capture))))
    (setq-local treesit-range-settings
                (apply
                 #'treesit-range-rules
                 (if perl-ts-highlight-verbatim
                     (append args
                             '(:host pod
                                     :embed perl
                                     :local t
                                     ((verbatim_paragraph (content) @cap))))
                   args))))
  (treesit-major-mode-setup))

(derived-mode-add-parents 'perl-ts-mode '(cperl-mode))

;;;###autoload
(when (boundp 'treesit-major-mode-remap-alist)
  (add-to-list 'treesit-major-mode-remap-alist
               '(perl-mode . perl-ts-mode)))

(add-to-list 'treesit-language-source-alist
             '(perl "https://github.com/tree-sitter-perl/tree-sitter-perl"
                    :revision "v2.1.4")
             t)
(add-to-list 'treesit-language-source-alist
             '(pod "https://github.com/tree-sitter-perl/tree-sitter-pod"
                   :revision "v1.1.0"))

(provide 'perl-ts-mode)

;;; perl-ts-mode.el ends here
