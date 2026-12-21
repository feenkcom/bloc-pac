Class {
	#name : #BlInfiniteSnapToAnyStrategy,
	#superclass : #BlInfiniteSnapStrategy,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToAnyStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	| aStartDelta aEndDelta |
	aStartDelta := BlInfiniteSnapStrategy start
			deltaFor: aTargetInterval
			in: aViewportInterval.
	aStartDelta > 0 ifTrue: [ ^ aStartDelta ].

	aEndDelta := BlInfiniteSnapStrategy end
			deltaFor: aTargetInterval
			in: aViewportInterval.
	^ aEndDelta min: 0
]
