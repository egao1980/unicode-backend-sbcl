(in-package #:unicode-backend-sbcl)

#+sbcl
(progn
  (defun %char (code-point)
    "CODE-POINT → CHARACTER (SBCL CHARACTER = Unicode scalar)."
    (code-char code-point))

  (defun %truth (x)
    "Normalize truthy sb-unicode predicate results (MEMBER tails, code points) → T/NIL."
    (and x t))

  (defun %name-spaces (name)
    "LATIN_CAPITAL_LETTER_A → LATIN CAPITAL LETTER A"
    (substitute #\Space #\_ (string name) :test #'char=))

  (defun %name-underscores (name)
    "LATIN CAPITAL LETTER A → LATIN_CAPITAL_LETTER_A"
    (substitute #\_ #\Space (string-upcase (string name)) :test #'char=))

  (defun %simple-from-string-map (mapper code-point &optional exceptions)
    "Simple mapping of CODE-POINT from the full string MAPPER: the one
character of a one-character result. A longer result has no simple
mapping unless EXCEPTIONS (alist code point → code point) lists one."
    (let* ((ch (%char code-point))
           (out (funcall mapper (string ch))))
      (if (= (length out) 1)
          (char-code (char out 0))
          (or (cdr (assoc code-point exceptions)) code-point))))
) ; progn
