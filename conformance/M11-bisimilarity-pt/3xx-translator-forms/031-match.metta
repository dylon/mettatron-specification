; Translator form: match — translates space and body; pattern is Prolog data
(person alice 30)
(person bob 25)
!(match &self (person $name $age) ($name $age))
