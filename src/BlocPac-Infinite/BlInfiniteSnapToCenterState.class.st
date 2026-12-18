Class {
	#name : #BlInfiniteSnapToCenterState,
	#superclass : #BlInfiniteSnapState,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToCenterState >> deltaFor: aTargetInterval in: aViewportInterval [
	^ (aViewportInterval x + aViewportInterval y - aTargetInterval x
		- aTargetInterval y) / 2
]
