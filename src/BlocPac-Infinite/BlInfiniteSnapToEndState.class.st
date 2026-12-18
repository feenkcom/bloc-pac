Class {
	#name : #BlInfiniteSnapToEndState,
	#superclass : #BlInfiniteSnapState,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToEndState >> deltaFor: aTargetInterval in: aViewportInterval [
	^ aViewportInterval y - aTargetInterval y
]
