Class {
	#name : #BlInfinitePositionRevealScroller,
	#superclass : #BlInfiniteLinearSmoothScroller,
	#instVars : [
		'isRevealing',
		'snapStrategy'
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
	| anOrientation aDelta aMovement aDuration |
	anOrientation := self layout orientation.
	aDelta := (anOrientation
			deltaToSnap: anElement
			using: (snapStrategy ifNil: [ BlInfiniteSnapStrategy any ])) negated.
	aDelta isZero ifTrue: [ ^ infiniteElement stopScroll ].

	isRevealing := true.
	aMovement := anOrientation isHorizontal
			ifTrue: [ aDelta @ 0 ]
			ifFalse: [ 0 @ aDelta ].
	aDuration := (self calculateTimeForDeceleration: aDelta abs)
			max: 100 milliSeconds.
	aScrollingAction
		update: aMovement
		duration: aDuration
		interpolator: decelerateInterpolator
]

{ #category : #accessing }
BlInfinitePositionRevealScroller >> snapStrategy: aSnapStrategy [
	snapStrategy := aSnapStrategy
]

{ #category : #scrolling }
BlInfinitePositionRevealScroller >> targetSeekScrollDistance [
	^ self layout orientation totalSpace / (2 * self targetSeekExtraScrollRatio)
		max: 1
]
