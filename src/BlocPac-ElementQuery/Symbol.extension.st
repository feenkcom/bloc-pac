Extension { #name : #Symbol }

{ #category : #'*BlocPac-ElementQuery' }
Symbol >> asElementQuerySelector [
	^ BlElementQueryByIdStep new elementId: self
]
