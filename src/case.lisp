(in-package #:unicode-backend-sbcl)

#+sbcl
(progn
  (defmethod backend-casefold ((backend sbcl-backend) string &key)
    (declare (ignore backend))
    (sb-unicode:casefold (string string)))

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

  (defmethod backend-simple-casefold ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:casefold code-point))

  (defmethod backend-simple-downcase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:lowercase code-point))

  (defmethod backend-simple-upcase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:uppercase code-point))

  (defmethod backend-simple-titlecase ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (%simple-from-string-map #'sb-unicode:titlecase code-point))
) ; progn
