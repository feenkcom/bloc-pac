Class {
	#name : #BlInfinitePositionRevealScroller,
	#superclass : #BlInfiniteLinearSmoothScroller,
	#instVars : [
		'isRevealing'
	],
	#category : #'BlocPac-Infinite-Scroller'
}

{ #category : #initialization }
BlInfinitePositionRevealScroller >> initialize [
	super initialize.	"The flinger must keep the same pixel scroller across seek and reveal."
	linearInterpolator := decelerateInterpolator.
	isRevealing := false
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> millisecondsPerInch [
	^ 75 milliSeconds
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> onScrollBy: aPoint [
	self isRunning ifFalse: [ ^ self ].
	targetElement := self childAtPosition: self targetPosition.
	targetElement
		ifNil: [ isRevealing ifTrue: [ ^ infiniteElement stopScroll ].
			^ super onScrollBy: aPoint ].

	pendingInitialRun := false.
	isRevealing
		ifFalse: [ self onTargetFound: targetElement action: action.
			self isRunning ifTrue: [ action runIfNecessaryOn: infiniteElement ] ]
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> onStop [
	super onStop.
	isRevealing := false
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> onTargetFound: anElement action: aScrollingAction [
	| aSnapState aDistance aDuration |
	aSnapState := BlInfiniteSnapState any.
	aDistance := ((self calculateDeltaXToMakeVisible: anElement snap: aSnapState)
			@ (self calculateDeltaYToMakeVisible: anElement snap: aSnapState)) negated.
	aDistance isZero ifTrue: [ ^ infiniteElement stopScroll ].

	isRevealing := true.
	aDuration := (self calculateTimeForDeceleration: aDistance r)
			max: 100 milliSeconds.
	aScrollingAction
		update: aDistance
		duration: aDuration
		interpolator: decelerateInterpolator
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> targetSeekScrollDistance [
	^ self layout orientation totalSpace / (2 * self targetSeekExtraScrollRatio)
		max: 1
]
