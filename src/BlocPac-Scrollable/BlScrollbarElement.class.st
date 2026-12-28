Class {
	#name : #BlScrollbarElement,
	#superclass : #BlElement,
	#instVars : [
		'scrollable',
		'thumb',
		'minimumSize',
		'dragPosition',
		'track',
		'scrollHandler',
		'alwaysVisible',
		'extentHandler',
		'dragHandlers',
		'trackPressHandler',
		'dragSource',
		'dragStartPointer',
		'dragStartThumbPosition'
	],
	#category : #'BlocPac-Scrollable-Core'
}

{ #category : #'private - event handling' }
BlScrollbarElement >> acceptsTrackPress: anEvent [
	| target |
	(trackPressHandler notNil
		and: [ self isAttachedToScrollable and: [ anEvent primaryButtonPressed ] ])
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

{ #category : #private }
BlScrollbarElement >> clampedThumbPosition: aPoint [
	^ aPoint * self scrollAxis min: self extent - thumb extent max: 0 @ 0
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
	"Disable scrolling by pressing or dragging the track. The thumb is still draggable."

	trackPressHandler
		ifNotNil: [ self removeEventHandler: trackPressHandler.
			trackPressHandler := nil ].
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
	self initializeScrollHandlers.
	self initializeDragHandlers.
	self track: self defaultTrack.
	self thumb: self defaultThumb
]

{ #category : #initialization }
BlScrollbarElement >> initializeDragHandlers [
	dragHandlers := {BlEventHandler
				on: BlDragStartEvent
				do: [ :anEvent | self onDragStartedBy: anEvent ].
			BlEventHandler on: BlDragEvent do: [ :anEvent | self onDragMoved: anEvent ].
			BlEventHandler
				on: BlDragEndEvent
				do: [ :anEvent | self onDragReleased: anEvent ]}.
	dragHandlers do: [ :aHandler | self addEventHandler: aHandler ].
	trackPressHandler := BlEventHandler
			on: BlMouseDownEvent
			do: [ :anEvent | self onTrackMouseDown: anEvent ].
	self addEventHandler: trackPressHandler
]

{ #category : #initialization }
BlScrollbarElement >> initializeScrollHandlers [
	scrollHandler := BlEventHandler
			on: BlElementScrolledEvent
			do: [ :anEvent | self onScrolled: anEvent currentTarget ].
	extentHandler := BlEventHandler
			on: BlElementExtentChangedEvent
			do: [ :anEvent | self onScrolled: anEvent currentTarget ].
	self
		when: BlMouseWheelEvent
		do: [ :anEvent | self forwardMouseWheelEvent: anEvent ]
]

{ #category : #testing }
BlScrollbarElement >> isActiveDragEvent: anEvent [
	"A thumb's drag-end event also bubbles through the scrollbar."

	^ dragSource notNil
		and: [ anEvent gestureSource == dragSource
				and: [ anEvent currentTarget == dragSource ] ]
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> isAttachedToScrollable [
	^ scrollable isNotNil
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragEnded [
	dragSource := nil.
	dragStartPointer := nil.
	dragStartThumbPosition := nil.
	dragPosition := nil
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragMoved: anEvent [
	| aPointerPosition aThumbPosition |
	(self isActiveDragEvent: anEvent) ifFalse: [ ^ self ].
	aPointerPosition := self globalPointToLocal: anEvent position.
	aThumbPosition := dragSource == thumb
			ifTrue: [ | aDelta |
				aDelta := aPointerPosition - (self globalPointToLocal: dragStartPointer).
				self clampedThumbPosition: dragStartThumbPosition + aDelta rounded ]
			ifFalse: [ self thumbPositionCenteredAt: aPointerPosition ].
	self dragThumbTo: aThumbPosition.
	anEvent consumed: true
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragReleased: anEvent [
	(self isActiveDragEvent: anEvent) ifTrue: [ self onDragEnded ]
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragStarted [
	dragPosition := nil
]

{ #category : #'event handling' }
BlScrollbarElement >> onDragStartedBy: anEvent [
	| aSource |
	aSource := anEvent currentTarget.
	(aSource == thumb
		ifTrue: [ self isAttachedToScrollable and: [ anEvent primaryButtonPressed ] ]
		ifFalse: [ aSource == self and: [ self acceptsTrackPress: anEvent ] ])
		ifFalse: [ ^ self ].

	self onDragStarted.
	dragSource := aSource.
	dragSource == thumb
		ifTrue: [ dragStartPointer := anEvent position.
			dragStartThumbPosition := thumb constraints position ].
	anEvent consumed: true
]

{ #category : #'hooks - scrolling' }
BlScrollbarElement >> onScrolled: aScrollable [
	self isAttachedToScrollable
		ifFalse: [ ^ self ].

	self updateScrollPosition
]

{ #category : #'private - event handling' }
BlScrollbarElement >> onTrackMouseDown: anEvent [
	(self acceptsTrackPress: anEvent)
		ifTrue: [ self scrollTo: (self thumbPositionCenteredAt: anEvent localPosition) ]
]

{ #category : #'private - thumb' }
BlScrollbarElement >> registerThumb: anElement [
	dragHandlers do: [ :aHandler | anElement addEventHandler: aHandler ]
]

{ #category : #'api - scrollbar' }
BlScrollbarElement >> releaseThumb [
	"Stop handling drags on my thumb so it can be reused by another scrollbar."

	thumb ifNotNil: [ :aThumb | self unregisterThumb: aThumb ]
]

{ #category : #private }
BlScrollbarElement >> scrollAxis [
	^ self subclassResponsibility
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
	^ self clampedThumbPosition: aPoint - (thumb extent / 2)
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
	dragHandlers do: [ :aHandler | anElement removeEventHandler: aHandler ].
	self onDragEnded
]

{ #category : #'private - scrolling' }
BlScrollbarElement >> updateScrollPosition [
	self subclassResponsibility
]
