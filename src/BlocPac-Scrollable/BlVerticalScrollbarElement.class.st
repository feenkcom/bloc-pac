Class {
	#name : #BlVerticalScrollbarElement,
	#superclass : #BlScrollbarElement,
	#instVars : [
		'isSeeking'
	],
	#category : #'BlocPac-Scrollable-Core'
}

{ #category : #private }
BlVerticalScrollbarElement >> beginSeeking [
	isSeeking := self isAttachedToScrollable
			and: [ scrollable canScrollVertically and: [ scrollable beginScrollSeek ] ].
	^ isSeeking
]

{ #category : #initialization }
BlVerticalScrollbarElement >> defaultPullHandler [
	^ BlPullHandler new beVertical
]

{ #category : #initialization }
BlVerticalScrollbarElement >> defaultThumb [
	^ BlElement new
		width: 10;
		constraintsDo: [ :c |
			c vertical matchParent.
			c frame vertical weight: 0.25 ];
		background: Color gray
]

{ #category : #initialization }
BlVerticalScrollbarElement >> defaultTrack [
	<return: #BlElement>
	
	^ (BlElement new
		background: (Color black alpha: 0.25);
		constraintsDo: [ :c |
			c horizontal exact: 1.
			c vertical matchParent.
			c frame horizontal alignCenter ])
]

{ #category : #private }
BlVerticalScrollbarElement >> endSeeking [
	| aScrollable |
	isSeeking ifFalse: [ ^ self ].
	isSeeking := false.
	aScrollable := scrollable.
	aScrollable endScrollSeek.
	aScrollable isLayoutRequested
		ifTrue: [ aScrollable
				when: BlElementLayoutComputedEvent
				doOnce: [ scrollable == aScrollable ifTrue: [ self updateScrollPosition ] ] ]
		ifFalse: [ self updateScrollPosition ]
]

{ #category : #initialization }
BlVerticalScrollbarElement >> initialize [
	super initialize.
	isSeeking := false.

	self
		constraintsDo: [ :c | 
			c horizontal fitContent.
			c vertical matchParent ]
]

{ #category : #'event handling' }
BlVerticalScrollbarElement >> onDragEnded [
	super onDragEnded.
	self endSeeking
]

{ #category : #'event handling' }
BlVerticalScrollbarElement >> onDragStarted [
	super onDragStarted.
	self beginSeeking ifTrue: [ dragPosition := thumb position ]
]

{ #category : #'event handling' }
BlVerticalScrollbarElement >> onDragged: anEvent [
	isSeeking ifFalse: [ ^ super onDragged: anEvent ].
	self seekThumbTo: anEvent newPosition
]

{ #category : #'private - scrolling' }
BlVerticalScrollbarElement >> scrollTo: aPoint [
	| scrollingBy oldPosition |
	self isAttachedToScrollable ifFalse: [ ^ self ].
	(dragPosition isNil and: [ self beginSeeking ])
		ifTrue: [ [ self seekThumbTo: aPoint ] ensure: [ self endSeeking ].
			^ self ].
	oldPosition := dragPosition
			ifNil: [ self thumb position ]
			ifNotNil: [ dragPosition ].

	scrollingBy := self
			computeScrollDeltaFrom: oldPosition y
			to: aPoint y
			offset: scrollable computeVerticalScrollOffset
			range: (scrollable computeVerticalScrollRange
					- scrollable computeVerticalScrollExtent max: 0.0)
			length: (self height - thumb height max: 0.0).

	scrollingBy isZero ifTrue: [ ^ self ].

	scrollable scrollBy: 0.0 @ scrollingBy.

	dragPosition
		ifNil: [ self thumb relocate: aPoint ]
		ifNotNil: [ dragPosition := aPoint ]
]

{ #category : #private }
BlVerticalScrollbarElement >> seekThumbTo: aPoint [
	| travel thumbTop position aScrollable |
	self height isZero ifTrue: [ ^ self ].
	travel := self height - thumb height max: 0.0.
	thumbTop := (aPoint y max: 0.0) min: travel.
	position := 0 @ thumbTop.
	thumb constraints frame vertical alignTopAt: thumbTop / self height.
	thumb relocate: position.
	(travel isZero or: [ position = dragPosition ]) ifTrue: [ ^ self ].
	dragPosition ifNotNil: [ dragPosition := position ].
	aScrollable := scrollable.
	aScrollable seekToFraction: thumbTop / travel.
	aScrollable dispatchEvent: (BlScrollbarSeekRequestedEvent new source: self)
]

{ #category : #'private - scrolling' }
BlVerticalScrollbarElement >> updateScrollPosition [
	| verticalContentLength verticalScrollOffset verticalScrollExtent scrollDistance realThumbWeight thumbTop y thumbConstraints thumbFrameConstraints |
	isSeeking ifTrue: [ ^ self ].
	(scrollable height closeTo: 0.0 precision: 0.1) ifTrue: [ ^ self ].
	verticalContentLength := scrollable computeVerticalScrollRange.
	verticalContentLength isZero ifTrue: [ ^ self ].
	verticalScrollOffset := scrollable computeVerticalScrollOffset.
	verticalScrollExtent := scrollable computeVerticalScrollExtent.
	scrollDistance := verticalContentLength - verticalScrollExtent.
	alwaysVisible
		ifFalse: [ self
				visibility: (scrollDistance > 0
						ifTrue: [ BlVisibility visible ]
						ifFalse: [ BlVisibility hidden ]) ].
	realThumbWeight := ((verticalScrollExtent / verticalContentLength) asFloat
			max: minimumSize) min: 1.0.
	thumbTop := scrollDistance > 0
			ifTrue: [ ((verticalScrollOffset / scrollDistance) asFloat max: 0.0) min: 1.0 ]
			ifFalse: [ 0.0 ].
	thumbTop := thumbTop * (1.0 - realThumbWeight).
	y := self height * thumbTop.
	thumbConstraints := thumb constraints.
	thumbFrameConstraints := thumbConstraints frame vertical.
	thumbFrameConstraints alignTopAt: thumbTop.	"Request layout only for a size change to preserve small scrolls with fitContentLimited. [[feenkcom/gtoolkit#4267]]"
	((thumbFrameConstraints weight closeTo: realThumbWeight) not
		or: [ thumbConstraints vertical resizer isMatchParent not ])
		ifTrue: [ thumbConstraints vertical matchParent.
			thumbFrameConstraints weight: realThumbWeight.
			thumb requestLayout ].
	thumb relocate: 0 @ y
]
