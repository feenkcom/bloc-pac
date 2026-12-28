Class {
	#name : #BlInfiniteSnapStrategyExamples,
	#superclass : #Object,
	#category : #'BlocPac-Infinite-Examples'
}

{ #category : #examples }
BlInfiniteSnapStrategyExamples >> snapToAnyPrefersLeadingEdgeForOversizedTarget [
	<gtExample>
	<return: #BlInfiniteSnapStrategy>
	| aState aViewport |
	aState := BlInfiniteSnapStrategy any.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: -10 @ 125 in: aViewport) equals: 30.
	self assert: (aState deltaFor: 25 @ 135 in: aViewport) equals: -15.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStrategyExamples >> snapToAnyRevealsClippedTargets [
	<gtExample>
	<return: #BlInfiniteSnapStrategy>
	| aState aViewport |
	aState := BlInfiniteSnapStrategy any.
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
BlInfiniteSnapStrategyExamples >> snapToCenterAlignsMidpoints [
	<gtExample>
	<return: #BlInfiniteSnapStrategy>
	| aState aViewport |
	aState := BlInfiniteSnapStrategy center.
	aViewport := 20 @ 121.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: 25.5.
	self assert: (aState deltaFor: 95 @ 116 in: aViewport) equals: -35.
	self assert: (aState deltaFor: -20 @ 161 in: aViewport) equals: 0.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStrategyExamples >> snapToEndAlignsTrailingEdge [
	<gtExample>
	<return: #BlInfiniteSnapStrategy>
	| aState aViewport |
	aState := BlInfiniteSnapStrategy end.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: 65.
	self assert: (aState deltaFor: 105 @ 135 in: aViewport) equals: -15.
	self assert: (aState deltaFor: 100 @ 120 in: aViewport) equals: 0.
	^ aState
]

{ #category : #examples }
BlInfiniteSnapStrategyExamples >> snapToStartAlignsLeadingEdge [
	<gtExample>
	<return: #BlInfiniteSnapStrategy>
	| aState aViewport |
	aState := BlInfiniteSnapStrategy start.
	aViewport := 20 @ 120.
	self assert: (aState deltaFor: 5 @ 40 in: aViewport) equals: 15.
	self assert: (aState deltaFor: 35 @ 55 in: aViewport) equals: -15.
	self assert: (aState deltaFor: 20 @ 55 in: aViewport) equals: 0.
	^ aState
]
