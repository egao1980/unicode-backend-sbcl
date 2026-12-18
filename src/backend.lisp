(in-package #:unicode-backend-sbcl)

(defclass sbcl-backend (unicode-backend) ()
  (:documentation "unicode-protocol backend over SBCL sb-unicode."))

(defvar *sbcl-backend* nil)

(defmethod backend-capabilities ((backend sbcl-backend))
  #+sbcl
  '(:properties :normalize :casefold :script :char-name)
  #-sbcl
  '())

(defmethod backend-tier ((backend sbcl-backend))
  "Tier 2: the implementation's own Unicode tables (sb-unicode)."
  :native)

(defmethod backend-available-p ((backend sbcl-backend))
  "Only on SBCL."
  #+sbcl t
  #-sbcl nil)

(defun use-sbcl-backend (&optional (backend (or *sbcl-backend*
                                                (setf *sbcl-backend*
                                                      (make-instance 'sbcl-backend)))))
  "Set the SBCL backend as *UNICODE-BACKEND* explicitly, whatever else is
registered. Loading the system only registers it. Returns BACKEND."
  (use-unicode-backend backend)
  backend)

#+sbcl
(register-unicode-backend (or *sbcl-backend*
                              (setf *sbcl-backend* (make-instance 'sbcl-backend))))
