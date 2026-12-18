Class {
	#name : #BlInfiniteSnapStrategy,
	#superclass : #Object,
	#classInstVars : [
		'uniqueInstance'
	],
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> any [
	^ BlInfiniteSnapToAnyStrategy uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> center [
	^ BlInfiniteSnapToCenterStrategy uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> end [
	^ BlInfiniteSnapToEndStrategy uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> none [
	^ BlInfiniteNoSnapStrategy uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> start [
	^ BlInfiniteSnapToStartStrategy uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapStrategy class >> uniqueInstance [
	^ uniqueInstance ifNil: [ uniqueInstance := self new ]
]

{ #category : #scrolling }
BlInfiniteSnapStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	"Each point holds the start and end coordinates along one axis."

	^ self subclassResponsibility
]

{ #category : #testing }
BlInfiniteSnapStrategy >> isNone [
	^ false
]
