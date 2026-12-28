Class {
	#name : #BlInfiniteSnapToCenterStrategy,
	#superclass : #BlInfiniteSnapStrategy,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToCenterStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	^ (aViewportInterval x + aViewportInterval y - aTargetInterval x
		- aTargetInterval y) / 2
]
