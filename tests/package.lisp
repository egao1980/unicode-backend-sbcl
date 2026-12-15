(defpackage #:unicode-backend-sbcl/tests
  (:use #:cl #:rove #:unicode-protocol #:unicode-backend-sbcl))

(in-package #:unicode-backend-sbcl/tests)

(defun %s (&rest cps)
  (map 'string #'code-char cps))

(deftest backend-installed
  (ok (typep *unicode-backend* 'sbcl-backend))
  (dolist (cap '(:properties :normalize :casefold :script :char-name))
    (ok (member cap (backend-capabilities *unicode-backend*))
        (format nil "capability ~s" cap)))
  (ok (not (member :idna (backend-capabilities *unicode-backend*))))
  (ok (not (member :breaks (backend-capabilities *unicode-backend*))))
  (ok (not (member :uset (backend-capabilities *unicode-backend*)))))

(deftest general-category-ascii
  (ok (eq (general-category #\A) :lu))
  (ok (eq (general-category #\a) :ll))
  (ok (eq (general-category #\1) :nd))
  (ok (eq (general-category #\Space) :zs)))

(deftest binary-predicates
  (ok (alphabetic-p #\A))
  (ok (not (alphabetic-p #\1)))
  (ok (uppercase-p #\A))
  (ok (lowercase-p #\a))
  (ok (digit-p #\7))
  (ok (whitespace-p #\Space))
  (ok (letter-p #\Z))
  (ok (letter-or-digit-p #\9))
  (ok (hex-digit-p #\F)))

(deftest numeric-and-names
  (ok (= (numeric-value #\5) 5))
  (ok (search "LATIN CAPITAL LETTER A" (unicode-name #\A)))
  (ok (= (lookup-name "LATIN CAPITAL LETTER A") #x0041)))

(deftest script-and-block
  (ok (eq (script #\A) :latin))
  (ok (eq (unicode-block #\A) :basic-latin)))

(deftest nfc-nfd
  (let* ((decomp (%s #x65 #x301))
         (comp (string (code-char #x00E9))))
    (ok (string= (normalize decomp :form :nfc) comp))
    (ok (string= (normalize comp :form :nfd) decomp))
    (ok (normalized-p comp :form :nfc))))

(deftest nfkc-ligature
  (ok (string= (normalize (string (code-char #xFB01)) :form :nfkc) "fi")))

(deftest casefold-and-string-case
  (ok (string= (casefold "ß") "ss"))
  (ok (string= (casefold "Straße") "strasse"))
  (ok (string= (downcase "AbC") "abc"))
  (ok (string= (upcase "AbC") "ABC"))
  (ok (string= (titlecase "hello world") "Hello World")))

(deftest titlecase-word-starts
  (ok (string= (titlecase "1st place") "1st Place"))
  (ok (string= (titlecase "123abc def") "123abc Def"))
  (ok (string= (titlecase "21st-century") "21st-Century"))
  (ok (string= (titlecase (%s #x663 #x61 #x62 #x63)) (%s #x663 #x61 #x62 #x63)))
  (ok (string= (titlecase "'quoted' words") "'Quoted' Words")))

(deftest titlecase-final-sigma
  (ok (string= (titlecase "ΟΔΟΣ ΑΣ") "Οδος Ας"))
  (ok (string= (titlecase "ΆΣ ΣΑ") "Άς Σα"))
  (ok (string= (titlecase "Σ") "Σ")))

;;; tests/fixtures/titlecase-icu.sexp and its generator are copied from
;;; egao1980/unicode-backend-cl-unicode 0.1.3 (commit 4d428da), ICU4C 79.
(defun %titlecase-fixture ()
  (with-open-file (in (asdf:system-relative-pathname
                       "unicode-backend-sbcl" "tests/fixtures/titlecase-icu.sexp")
                      :external-format :utf-8)
    (with-standard-io-syntax (read in))))

(deftest titlecase-icu-parity
  (let* ((rows (%titlecase-fixture))
         (misses (remove-if (lambda (row) (string= (titlecase (first row)) (second row)))
                            rows)))
    (ok (= (length rows) 74))
    (ok (null misses)
        (format nil "~d of ~d agree with ICU; misses: ~s"
                (- (length rows) (length misses)) (length rows)
                (mapcar (lambda (row) (list (first row) (titlecase (first row)) (second row)))
                        misses)))))

(deftest mirror-and-age
  (ok (= (mirror-char #\() (char-code #\))))
  (ok (equal (age #\A) '(1 1))))
