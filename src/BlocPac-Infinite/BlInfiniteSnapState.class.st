Class {
	#name : #BlInfiniteSnapState,
	#superclass : #Object,
	#classInstVars : [
		'uniqueInstance'
	],
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #'instance creation' }
BlInfiniteSnapState class >> any [
	^ BlInfiniteSnapToAnyState uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapState class >> center [
	^ BlInfiniteSnapToCenterState uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapState class >> end [
	^ BlInfiniteSnapToEndState uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapState class >> none [
	^ BlInfiniteNoSnapState uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapState class >> start [
	^ BlInfiniteSnapToStartState uniqueInstance
]

{ #category : #'instance creation' }
BlInfiniteSnapState class >> uniqueInstance [
	^ uniqueInstance ifNil: [ uniqueInstance := self new ]
]

{ #category : #scrolling }
BlInfiniteSnapState >> deltaFor: aTargetInterval in: aViewportInterval [
	"Each point holds the start and end coordinates along one axis."

	^ self subclassResponsibility
]

{ #category : #testing }
BlInfiniteSnapState >> isNone [
	^ false
]
