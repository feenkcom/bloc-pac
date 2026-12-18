Class {
	#name : #BlInfiniteSnapStateExamples,
	#superclass : #Object,
	#category : #'BlocPac-Infinite-Examples'
}

{ #category : #examples }
BlInfiniteSnapStateExamples >> snapToAnyPrefersLeadingEdgeForOversizedTarget [
	<gtExample>
	<return: #BlInfiniteSnapState>
	| aState aViewport |
	aState := BlInfiniteSnapState any.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: -10 @ 125 in: aViewport) equals: 30.
	self assert: (aState deltaFor: 25 @ 135 in: aViewport) equals: -15.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStateExamples >> snapToAnyRevealsClippedTargets [
	<gtExample>
	<return: #BlInfiniteSnapState>
	| aState aViewport |
	aState := BlInfiniteSnapState any.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: 0.
	self assert: (aState deltaFor: 20 @ 120 in: aViewport) equals: 0.
	self assert: (aState deltaFor: 5 @ 40 in: aViewport) equals: 15.
	self assert: (aState deltaFor: 105 @ 135 in: aViewport) equals: -15.
	self assert: (aState deltaFor: 0 @ 10 in: aViewport) equals: 20.
	self assert: (aState deltaFor: 130 @ 150 in: aViewport) equals: -30.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStateExamples >> snapToCenterAlignsMidpoints [
	<gtExample>
	<return: #BlInfiniteSnapState>
	| aState aViewport |
	aState := BlInfiniteSnapState center.
	aViewport := 20 @ 121.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: 25.5.
	self assert: (aState deltaFor: 95 @ 116 in: aViewport) equals: -35.
	self assert: (aState deltaFor: -20 @ 161 in: aViewport) equals: 0.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStateExamples >> snapToEndAlignsTrailingEdge [
	<gtExample>
	<return: #BlInfiniteSnapState>
	| aState aViewport |
	aState := BlInfiniteSnapState end.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: 65.
	self assert: (aState deltaFor: 105 @ 135 in: aViewport) equals: -15.
	self assert: (aState deltaFor: 100 @ 120 in: aViewport) equals: 0.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStateExamples >> snapToStartAlignsLeadingEdge [
	<gtExample>
	<return: #BlInfiniteSnapState>
	| aState aViewport |
	aState := BlInfiniteSnapState start.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: 5 @ 40 in: aViewport) equals: 15.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: -15.
	self assert: (aState deltaFor: 20 @ 55 in: aViewport) equals: 0.
	^ aState
]
