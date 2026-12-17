(in-package #:unicode-backend-sbcl)

#+sbcl
(progn
  (defparameter *proplist-properties*
    '(:white-space :bidi-control :join-control :dash :hyphen :quotation-mark
      :terminal-punctuation :other-math :hex-digit :ascii-hex-digit
      :other-alphabetic :ideographic :diacritic :extender :other-lowercase
      :other-uppercase :noncharacter-code-point :other-grapheme-extend
      :ids-binary-operator :ids-trinary-operator :ids-unary-operator :radical
      :unified-ideograph :other-default-ignorable-code-point :deprecated
      :soft-dotted :logical-order-exception :other-id-start :other-id-continue
      :id-compat-math-continue :id-compat-math-start :sentence-terminal
      :variation-selector :pattern-white-space :pattern-syntax
      :prepended-concatenation-mark :regional-indicator :modifier-combining-mark
      :math :alphabetic :lowercase :uppercase :cased :case-ignorable
      :changes-when-lowercased :changes-when-uppercased :changes-when-titlecased
      :changes-when-casefolded :changes-when-casemapped :id-start :id-continue
      :xid-start :xid-continue :default-ignorable-code-point :grapheme-extend
      :grapheme-base :grapheme-link :emoji :emoji-presentation :emoji-modifier
      :emoji-modifier-base :emoji-component :extended-pictographic)
    "Binary properties sb-unicode:proplist-p answers (PropList.txt,
DerivedCoreProperties.txt, emoji-data.txt), as protocol keywords.")
  (defun %proplist-key (property)
    "PROPERTY when sb-unicode:proplist-p answers it, else NIL."
    (and (member property *proplist-properties* :test #'eq) property))

  (defmethod backend-binary-property-p ((backend sbcl-backend) code-point property)
    "Any binary property of *PROPLIST-PROPERTIES*, :BIDI-MIRRORED and
:POSIX-BLANK. Any other PROPERTY signals UNICODE-UNSUPPORTED."
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (case property
        (:bidi-mirrored (%truth (sb-unicode:mirrored-p ch)))
        (:posix-blank
         (or (char= ch #\Tab)
             (eq (sb-unicode:general-category ch) :zs)))
        (otherwise
         (let ((key (%proplist-key property)))
           (unless key
             (error 'unicode-unsupported
                    :code-point code-point
                    :capability :properties
                    :message (format nil "unicode-backend-sbcl has no binary property ~s"
                                     property)))
           (%truth (sb-unicode:proplist-p ch key)))))))

  (defmethod backend-int-property ((backend sbcl-backend) code-point property)
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (ecase property
        (:general-category (sb-unicode:general-category ch))
        (:bidi-class (sb-unicode:bidi-class ch))
        (:canonical-combining-class (sb-unicode:combining-class ch))
        (:block (sb-unicode:char-block ch))
        (:script (sb-unicode:script ch))
        (:east-asian-width (sb-unicode:east-asian-width ch))
        (:word-break (sb-unicode:word-break-class ch)))))

  (defmethod backend-script-extensions ((backend sbcl-backend) code-point)
    ;; sb-unicode has Script only, not Script_Extensions.
    (list (backend-int-property backend code-point :script)))

  (defmethod backend-char-name ((backend sbcl-backend) code-point &key (choice :unicode))
    (declare (ignore backend))
    (let ((ch (%char code-point)))
      (ecase choice
        (:unicode
         (let ((n (char-name ch)))
           (when n (%name-spaces n))))
        (:alias nil)
        (:extended
         (or (let ((n (char-name ch)))
               (when n (%name-spaces n)))
             (sb-unicode:unicode-1-name ch))))))

  (defmethod backend-lookup-name ((backend sbcl-backend) name)
    (declare (ignore backend))
    (let ((ch (or (name-char (%name-underscores name))
                  (name-char name))))
      (when ch (char-code ch))))

  (defmethod backend-numeric-value ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (sb-unicode:numeric-value (%char code-point)))

  (defmethod backend-digit-value ((backend sbcl-backend) code-point &key (radix 10))
    (declare (ignore backend))
    (let* ((ch (%char code-point))
           (v (or (sb-unicode:digit-value ch)
                  (digit-char-p ch radix))))
      (when (and (integerp v) (< v radix))
        v)))

  (defmethod backend-mirror-char ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (let ((m (sb-unicode:bidi-mirroring-glyph (%char code-point))))
      (if m (char-code m) code-point)))

  (defmethod backend-age ((backend sbcl-backend) code-point)
    (declare (ignore backend))
    (multiple-value-bind (major minor) (sb-unicode:age (%char code-point))
      (when major
        (list major (or minor 0)))))

  (defmethod backend-property-value-name ((backend sbcl-backend) property value &key short)
    (declare (ignore backend property short))
    (if (keywordp value)
        (string-downcase (symbol-name value))
        (princ-to-string value)))
) ; progn
