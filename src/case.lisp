(in-package #:unicode-backend-sbcl)

#+sbcl
(progn
  (defun %cherokee-fold (code-point)
    "CaseFolding.txt for Cherokee: small letters fold to the capitals
(U+AB70–ABBF → U+13A0–13EF, U+13F8–13FD → U+13F0–13F5); capitals stay."
    (cond ((<= #xAB70 code-point #xABBF) (- code-point (- #xAB70 #x13A0)))
          ((<= #x13F8 code-point #x13FD) (- code-point 8))
          (t code-point)))
  (defun %cherokee-p (char)
    "A Cherokee letter with a case pair: U+13A0–13F5, U+13F8–13FD, U+AB70–ABBF."
    (let ((c (char-code char)))
      (or (<= #x13A0 c #x13F5) (<= #x13F8 c #x13FD) (<= #xAB70 c #xABBF))))
  (defmethod backend-casefold ((backend sbcl-backend) string &key)
    "Full case folding (CaseFolding.txt C+F). Cherokee is folded here:
sb-unicode:casefold (SBCL 2.6.11) swaps the Cherokee case pairs instead."
    (declare (ignore backend))
    (let ((string (string string)))
      (if (notany #'%cherokee-p string)
          (sb-unicode:casefold string)
          (with-output-to-string (out)
            (let ((start 0))
              (loop for i = (position-if #'%cherokee-p string :start start)
                    do (write-string (sb-unicode:casefold (subseq string start (or i (length string))))
                                     out)
                       (unless i (return))
                       (write-char (code-char (%cherokee-fold (char-code (char string i)))) out)
                       (setf start (1+ i))))))))

  (defmethod backend-downcase ((backend sbcl-backend) string &key)
    (declare (ignore backend))
    (sb-unicode:lowercase (string string)))

  (defmethod backend-upcase ((backend sbcl-backend) string &key)
    (declare (ignore backend))
    (sb-unicode:uppercase (string string)))

  (defun %title-start-p (char)
    "ICU root titlecase start: letter, number, symbol or private use; Lm only when cased."
    (let ((gc (sb-unicode:general-category char)))
      (or (member gc '(:lu :ll :lt :lo :nd :nl :no :sm :sc :sk :so :co))
          (and (eq gc :lm) (sb-unicode:cased-p char)))))
  (defun %final-sigma-p (string i)
    "Final_Sigma context (Unicode 3.13) for the char at I, over the whole STRING."
    (flet ((cased-from (start end step)
             (loop for j = start then (+ j step)
                   until (= j end)
                   do (let ((c (char string j)))
                        (unless (sb-unicode:case-ignorable-p c)
                          (return (sb-unicode:cased-p c)))))))
      (and (cased-from (1- i) -1 -1)
           (not (cased-from (1+ i) (length string) 1)))))
  (defun %titlecase-word (string start end out)
    "ICU root toTitle on the word [START, END): copy up to the first title-start char,
titlecase it, lowercase the rest (full mappings, Final_Sigma over STRING)."
    (let ((title (loop for i from start below end
                       when (%title-start-p (char string i)) return i)))
      (if (null title)
          (write-string string out :start start :end end)
          (progn
            (write-string string out :start start :end title)
            (write-string (sb-unicode:titlecase (string (char string title))) out)
            (loop for i from (1+ title) below end
                  for c = (char string i)
                  do (if (and (char= c (code-char #x3a3)) (%final-sigma-p string i))
                         (write-char (code-char #x3c2) out)
                         (write-string (sb-unicode:lowercase (string c)) out)))))))
  (defmethod backend-titlecase ((backend sbcl-backend) string &key)
    "Word starts by UAX #29 (sb-unicode:words), then ICU root toTitle per word.
sb-unicode:titlecase alone capitalises after digits and loses Final_Sigma."
    (declare (ignore backend))
    (let ((string (string string))
          (start 0))
      (with-output-to-string (out)
        (dolist (word (sb-unicode:words string))
          (let ((end (+ start (length word))))
            (%titlecase-word string start end out)
            (setf start end))))))

  ;;; Simple mappings that the full mapping cannot give: the full one is
  ;;; longer than one character, yet UnicodeData.txt (upper, lower) or
  ;;; CaseFolding.txt (C, S) has a simple one. UCD 18.0.0, the version of
  ;;; SBCL 2.6.11; tests/fixtures/simple-case-ucd.sexp checks every code point.
  (defparameter *simple-case-exceptions*
    '((:upcase (#x1F80 . #x1F88) (#x1F81 . #x1F89) (#x1F82 . #x1F8A) (#x1F83 . #x1F8B)
               (#x1F84 . #x1F8C) (#x1F85 . #x1F8D) (#x1F86 . #x1F8E) (#x1F87 . #x1F8F)
               (#x1F90 . #x1F98) (#x1F91 . #x1F99) (#x1F92 . #x1F9A) (#x1F93 . #x1F9B)
               (#x1F94 . #x1F9C) (#x1F95 . #x1F9D) (#x1F96 . #x1F9E) (#x1F97 . #x1F9F)
               (#x1FA0 . #x1FA8) (#x1FA1 . #x1FA9) (#x1FA2 . #x1FAA) (#x1FA3 . #x1FAB)
               (#x1FA4 . #x1FAC) (#x1FA5 . #x1FAD) (#x1FA6 . #x1FAE) (#x1FA7 . #x1FAF)
               (#x1FB3 . #x1FBC) (#x1FC3 . #x1FCC) (#x1FF3 . #x1FFC))
      (:downcase (#x130 . #x69))
      (:casefold (#x1E9E . #xDF) (#x1F88 . #x1F80) (#x1F89 . #x1F81) (#x1F8A . #x1F82)
                 (#x1F8B . #x1F83) (#x1F8C . #x1F84) (#x1F8D . #x1F85) (#x1F8E . #x1F86)
                 (#x1F8F . #x1F87) (#x1F98 . #x1F90) (#x1F99 . #x1F91) (#x1F9A . #x1F92)
                 (#x1F9B . #x1F93) (#x1F9C . #x1F94) (#x1F9D . #x1F95) (#x1F9E . #x1F96)
                 (#x1F9F . #x1F97) (#x1FA8 . #x1FA0) (#x1FA9 . #x1FA1) (#x1FAA . #x1FA2)
                 (#x1FAB . #x1FA3) (#x1FAC . #x1FA4) (#x1FAD . #x1FA5) (#x1FAE . #x1FA6)
                 (#x1FAF . #x1FA7) (#x1FBC . #x1FB3) (#x1FCC . #x1FC3) (#x1FD3 . #x390)
                 (#x1FE3 . #x3B0) (#x1FFC . #x1FF3) (#xFB05 . #xFB06) (#x1DF95 . #xDF)))
    "Kind → alist of code point → simple mapping, for code points whose full
mapping is longer than one character.")
  (defmethod backend-simple-casefold ((backend sbcl-backend) code-point)
    (%simple-from-string-map (lambda (s) (backend-casefold backend s)) code-point
                             (cdr (assoc :casefold *simple-case-exceptions*))))

  (defmethod backend-simple-downcase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:lowercase code-point
                             (cdr (assoc :downcase *simple-case-exceptions*))))

  (defmethod backend-simple-upcase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:uppercase code-point
                             (cdr (assoc :upcase *simple-case-exceptions*))))

  (defmethod backend-simple-titlecase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:titlecase code-point))
) ; progn
