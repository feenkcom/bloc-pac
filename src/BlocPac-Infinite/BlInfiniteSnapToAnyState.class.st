Class {
	#name : #BlInfiniteSnapToAnyState,
	#superclass : #BlInfiniteSnapState,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToAnyState >> deltaFor: aTargetInterval in: aViewportInterval [
	| aStartDelta aEndDelta |
	aStartDelta := BlInfiniteSnapState start
			deltaFor: aTargetInterval
			in: aViewportInterval.
	aStartDelta > 0 ifTrue: [ ^ aStartDelta ].

	aEndDelta := BlInfiniteSnapState end
			deltaFor: aTargetInterval
			in: aViewportInterval.
	^ aEndDelta min: 0
]
