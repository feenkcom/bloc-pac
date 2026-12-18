Class {
	#name : #BlInfiniteNoSnapState,
	#superclass : #BlInfiniteSnapState,
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #scrolling }
BlInfiniteNoSnapState >> deltaFor: aTargetInterval in: aViewportInterval [
	^ 0
]

{ #category : #testing }
BlInfiniteNoSnapState >> isNone [
	^ true
]
