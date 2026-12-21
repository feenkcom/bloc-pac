Class {
	#name : #BlScrollbarElement,
	#superclass : #BlElement,
	#instVars : [
		'scrollable',
		'thumb',
		'minimumSize',
		'dragPosition',
		'pullHandler',
		'pullStartHandler',
		'pullEndHandler',
		'pullDragHandler',
		'track',
		'scrollHandler',
		'alwaysVisible',
		'extentHandler',
		'trackClickHandlers'
	],
	#category : #'BlocPac-Scrollable-Core'
}

{ #category : #'private - event handling' }
BlScrollbarElement >> acceptsTrackPress: anEvent [
	| target |
	(self isAttachedToScrollable and: [ anEvent primaryButtonPressed ])
		ifFalse: [ ^ false ].
	target := anEvent target.
	^ target == self or: [ target == track or: [ target hasParent: track ] ]
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> attachTo: aTBlScrollable [
	"Attach me to a given scrollable element (any element that implements TBlScrollable trait)"

	scrollable
		ifNotNil: [ self detachFrom: scrollable ].

	aTBlScrollable addEventHandler: scrollHandler.
	aTBlScrollable addEventHandler: extentHandler.
	scrollable := aTBlScrollable
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> beAlwaysVisible [
	"Don't hide the scrollbar when there is nothing to scroll. The scroll thumb will be visible at all times"
	alwaysVisible := true
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> computeScrollDeltaFrom: anOldDragPosition to: aNewDragPosition offset: aScrollOffset range: aScrollRange length: aScrollbarLength [
	| aPercentage scrollingBy |

	aScrollbarLength isZero
		ifTrue: [ ^ 0 ].

	(aNewDragPosition closeTo: anOldDragPosition epsilon: 0.5)
		ifTrue: [ ^ 0 ].

	aPercentage := ((aNewDragPosition - anOldDragPosition) / aScrollbarLength) asFloat.
	scrollingBy := aPercentage * aScrollRange.
	
	(scrollingBy closeTo: 0 epsilon: 0.5)
		ifTrue: [ ^ 0 ].
	
	^ scrollingBy
]

{ #category : #initialization }
BlScrollbarElement >> defaultPullHandler [
	^ self subclassResponsibility
]

{ #category : #initialization }
BlScrollbarElement >> defaultThumb [
	<return: #BlElement>

	^ self subclassResponsibility
]

{ #category : #initialization }
BlScrollbarElement >> defaultTrack [
	<return: #BlElement>
	
	^ self subclassResponsibility
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> detach [
	"Detach me from a scrollable element"

	scrollable
		ifNil: [ ^ self ].
		
	self detachFrom: scrollable
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> detachFrom: aTBlScrollable [
	"Detach me from a given scrollable element (any element that implements TBlScrollable trait)"

	aTBlScrollable removeEventHandler: scrollHandler.
	aTBlScrollable removeEventHandler: extentHandler.
	self onDragEnded.
	scrollable := nil
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> disableClickToScroll [
	"Disable an ability of scrolling by clicking on a scrollbar.
	In some applications, such as pager, it may be desirable to have a logical
	scrolling rather than pixel based."

	trackClickHandlers do: [ :aHandler | self removeEventHandler: aHandler ].
	self preventMouseEvents
]

{ #category : #private }
BlScrollbarElement >> dragThumbTo: aPoint [
	self isAttachedToScrollable ifFalse: [ ^ self ].
	dragPosition ifNil: [ dragPosition := thumb position ].
	self scrollTo: aPoint
]

{ #category : #'private - event handling' }
BlScrollbarElement >> forwardMouseWheelEvent: anEvent [
	| target forwarded |
	target := scrollable.
	(target isNil or: [ self hasParent: target ]) ifTrue: [ ^ self ].
	forwarded := anEvent copy.
	target dispatchEvent: forwarded.
	forwarded isConsumed ifTrue: [ anEvent consumed: true ]
]

{ #category : #initialization }
BlScrollbarElement >> initialize [
	super initialize.

	self layout: BlFrameLayout new.

	minimumSize := 0.05.
	alwaysVisible := false.

	scrollHandler := BlEventHandler
			on: BlElementScrolledEvent
			do: [ :anEvent | self onScrolled: anEvent currentTarget ].

	extentHandler := BlEventHandler
			on: BlElementExtentChangedEvent
			do: [ :anEvent | self onScrolled: anEvent currentTarget ].

	pullHandler := self defaultPullHandler.
	pullStartHandler := BlEventHandler
			on: BlPullStartEvent
			do: [ self onDragStarted ].
	pullDragHandler := BlEventHandler
			on: BlPullEvent
			do: [ :anEvent | self onDragged: anEvent ].
	pullEndHandler := BlEventHandler on: BlPullEndEvent do: [ self onDragEnded ].
	trackClickHandlers := {BlEventHandler
				on: BlMouseDownEvent
				do: [ :anEvent | self onTrackMouseDown: anEvent ].
			BlEventHandler
				on: BlDragStartEvent
				do: [ :anEvent | self onTrackDragStarted: anEvent ]}.
	trackClickHandlers do: [ :aHandler | self addEventHandler: aHandler ].
	self
		when: BlDragEvent do: [ :anEvent | self onTrackDragged: anEvent ];
		when: BlDragEndEvent
			do: [ :anEvent | anEvent gestureSource == self ifTrue: [ self onDragEnded ] ];
		when: BlMouseWheelEvent
			do: [ :anEvent | self forwardMouseWheelEvent: anEvent ].

	self track: self defaultTrack.
	self thumb: self defaultThumb
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> isAttachedToScrollable [
	^ scrollable isNotNil
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragEnded [
	dragPosition := nil
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragStarted [
	dragPosition := nil
]

{ #category : #'hooks - scrolling' }
BlScrollbarElement >> onDragged: anEvent [
	self dragThumbTo: anEvent newPosition
]

{ #category : #'hooks - scrolling' }
BlScrollbarElement >> onScrolled: aScrollable [
	self isAttachedToScrollable
		ifFalse: [ ^ self ].

	self updateScrollPosition
]

{ #category : #'private - event handling' }
BlScrollbarElement >> onTrackDragStarted: anEvent [
	(self acceptsTrackPress: anEvent) ifFalse: [ ^ self ].
	self onDragStarted.
	anEvent consumed: true
]

{ #category : #'private - event handling' }
BlScrollbarElement >> onTrackDragged: anEvent [
	anEvent gestureSource == self ifFalse: [ ^ self ].
	self dragThumbTo: (self thumbPositionCenteredAt: anEvent localPosition).
	anEvent consumed: true
]

{ #category : #'private - event handling' }
BlScrollbarElement >> onTrackMouseDown: anEvent [
	(self acceptsTrackPress: anEvent)
		ifTrue: [ self scrollTo: (self thumbPositionCenteredAt: anEvent localPosition) ]
]

{ #category : #'private - thumb' }
BlScrollbarElement >> registerThumb: anElement [
	anElement addEventHandler: pullHandler.
	anElement addEventHandler: pullStartHandler.
	anElement addEventHandler: pullDragHandler.
	anElement addEventHandler: pullEndHandler
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> releaseThumb [
	"Stop handling the pull events of my thumb, so that the thumb can be reused by another scrollbar"

	thumb ifNotNil: [ :aThumb | self unregisterThumb: aThumb ]
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> scrollTo: aPoint [
	self subclassResponsibility
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> thumb [
	<return: #BlElement>

	^ thumb
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> thumb: anElement [
	<return: #BlElement>
	
	thumb
		ifNotNil: [ :aCurrentThumb |
			self unregisterThumb: aCurrentThumb.
			self replaceChild: aCurrentThumb with: anElement as: #thumb ]
		ifNil: [ self addChild: anElement as: #thumb ].
	
	thumb := anElement.
	self registerThumb: thumb
]

{ #category : #private }
BlScrollbarElement >> thumbPositionCenteredAt: aPoint [
	^ pullHandler
		computePullDelta: (aPoint - (thumb extent / 2) min: self extent - thumb extent max: 0 @ 0)
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> track [
	<return: #BlElement>

	^ track
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> track: anElement [
	<return: #BlElement>
	track
		ifNotNil: [ :aCurrentTrack | 
			self
				replaceChild: aCurrentTrack
				with: anElement
				as: #track ]
		ifNil: [ self addChild: anElement as: #track ].

	track := anElement.
]

{ #category : #'private - thumb' }
BlScrollbarElement >> unregisterThumb: anElement [
	anElement removeEventHandler: pullHandler.
	anElement removeEventHandler: pullStartHandler.
	anElement removeEventHandler: pullDragHandler.
	anElement removeEventHandler: pullEndHandler.
	self onDragEnded
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> updateScrollPosition [
	self subclassResponsibility
]
