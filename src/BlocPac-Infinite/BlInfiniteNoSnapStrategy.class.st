Class {
	#name : #BlInfiniteNoSnapStrategy,
	#superclass : #BlInfiniteSnapStrategy,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteNoSnapStrategy >> deltaFor: aTargetInterval in: aViewportInterval [
	^ 0
]

{ #category : #testing }
BlInfiniteNoSnapStrategy >> isNone [
	^ true
]
