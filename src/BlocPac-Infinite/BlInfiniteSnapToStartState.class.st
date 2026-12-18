Class {
	#name : #BlInfiniteSnapToStartState,
	#superclass : #BlInfiniteSnapState,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToStartState >> deltaFor: aTargetInterval in: aViewportInterval [
	^ aViewportInterval x - aTargetInterval x
]
