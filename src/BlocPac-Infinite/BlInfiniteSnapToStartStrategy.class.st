Class {
	#name : #BlInfiniteSnapToStartStrategy,
	#superclass : #BlInfiniteSnapStrategy,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToStartStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	^ aViewportInterval x - aTargetInterval x
]
