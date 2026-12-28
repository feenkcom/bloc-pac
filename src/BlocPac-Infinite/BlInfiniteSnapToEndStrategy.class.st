Class {
	#name : #BlInfiniteSnapToEndStrategy,
	#superclass : #BlInfiniteSnapStrategy,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteSnapToEndStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	^ aViewportInterval y - aTargetInterval y
]
