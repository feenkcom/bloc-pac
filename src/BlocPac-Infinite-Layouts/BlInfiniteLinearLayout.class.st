Class {
	#name : #BlInfiniteLinearLayout,
	#superclass : #BlInfiniteLayout,
	#instVars : [
		'layoutState',
		'orientation',
		'lastStackFromEnd',
		'reverseLayout',
		'shouldReverseLayout',
		'stackFromEnd',
		'smoothScrollbarEnabled',
		'pendingScrollPosition',
		'pendingScrollPositionOffset',
		'anchorInfo',
		'pendingSnapStrategy',
		'allowEndGap',
		'seekDistance',
		'seekItemExtent',
		'seekReversed',
		'scrollbarExtentEstimate'
	],
	#category : #'BlocPac-Infinite-Layouts-Linear'
}

{ #category : #factory }
BlInfiniteLinearLayout class >> horizontal [
	^ self new beHorizontal
]

{ #category : #accessing }
BlInfiniteLinearLayout class >> invalidOffset [
	^ Float negativeInfinity
]

{ #category : #factory }
BlInfiniteLinearLayout class >> vertical [
	^ self new beVertical
]

{ #category : #private }
BlInfiniteLinearLayout >> alignPendingScrollIn: anOffsetSpace [
	| aSnapStrategy anElement anOrientation aDelta |
	aSnapStrategy := self pendingSnapStrategy.
	(aSnapStrategy isNone or: [ self state isPreLayout ])
		ifTrue: [ ^ anOffsetSpace ].
	anElement := self childAtPosition: pendingScrollPosition.
	anElement ifNil: [ ^ anOffsetSpace ].

	anOrientation := self orientation.
	aDelta := anOrientation deltaToSnap: anElement using: aSnapStrategy.
	(self scrollBy: aDelta negated) isZero ifTrue: [ ^ anOffsetSpace ].

	^ (anOrientation decoratedStart: self childClosestToStart)
		@ (anOrientation decoratedEnd: self childClosestToEnd)
]

{ #category : #accessing }
BlInfiniteLinearLayout >> allowEndGap: aBoolean [
	self assertNotInLayoutOrScroll.
	self allowsEndGap = aBoolean ifTrue: [ ^ self ].
	allowEndGap := aBoolean.
	self requestLayout
]

{ #category : #testing }
BlInfiniteLinearLayout >> allowsEndGap [
	^ allowEndGap == true
]

{ #category : #orientation }
BlInfiniteLinearLayout >> beHorizontal [
	self orientation: BlInfiniteHorizontalOrientation new
]

{ #category : #orientation }
BlInfiniteLinearLayout >> beVertical [
	self orientation: BlInfiniteVerticalOrientation new
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> beginScrollSeek [
	| itemCount hiddenItems hiddenItemCount |
	self endScrollSeek.
	itemCount := self scrollbarItemCount.
	itemCount isZero ifTrue: [ ^ false ].
	self computeScrollRange <= self computeScrollExtent ifTrue: [ ^ false ].
	hiddenItems := self scrollbarHiddenItems.
	hiddenItemCount := hiddenItems x + hiddenItems y.
	hiddenItemCount isZero ifTrue: [ ^ false ].
	seekItemExtent := self scrollbarEstimatedRangeInPixels / itemCount.
	seekDistance := hiddenItemCount * seekItemExtent.
	seekReversed := shouldReverseLayout.
	^ true
]

{ #category : #'scrolling - testing' }
BlInfiniteLinearLayout >> canScrollHorizontally [
	"@see BlInfiniteLayout>>canScrollHorizontally"
	<return: #Boolean>

	^ self orientation isHorizontal
]

{ #category : #'scrolling - testing' }
BlInfiniteLinearLayout >> canScrollVertically [
	"@see BlInfiniteLayout>>canScrollVertically"
	<return: #Boolean>

	^ self orientation isVertical
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> cancelPositionReveal [
	self pendingSnapStrategy isNone ifFalse: [ self clearPendingScrollPosition ].
	super cancelPositionReveal
]

{ #category : #'children - accessing' }
BlInfiniteLinearLayout >> childAtPosition: aPosition [
	"@see BlInfiniteLayout>>#childAtPosition:"
	<return: #BlElement or: nil>
	| aFirstChildPosition anElementPosition |

	self hasChildren
		ifFalse: [ ^ nil ].

	aFirstChildPosition := self childPositionOf: (self childAt: 1).
	anElementPosition := aPosition - aFirstChildPosition + 1.
	(anElementPosition between: 1 and: self childrenCount)
		ifTrue: [ 
			| anElement |
			anElement := self childAt: anElementPosition.
			(self childPositionOf: anElement) = aPosition
				"in pre-layout, this may not match"
				ifTrue: [ ^ anElement ] ].
	
	"fallback to traversal. This might be necessary in pre-layout."
	^ super childAtPosition: aPosition
]

{ #category : #'children - accessing' }
BlInfiniteLinearLayout >> childClosestToEnd [
	"Return the child closes to end.
	Sender should check if there is enough children"
	<return: #BlElement>

	^ self childAt: (shouldReverseLayout
		ifTrue: [ 1 ]
		ifFalse: [ self childrenCount ])
]

{ #category : #'children - accessing' }
BlInfiniteLinearLayout >> childClosestToStart [
	"Return the child closes to start.
	Sender should check if there is enough children"
	<return: #BlElement>

	^ self childAt: (shouldReverseLayout
		ifTrue: [ self childrenCount ]
		ifFalse: [ 1 ])
]

{ #category : #private }
BlInfiniteLinearLayout >> clearPendingScrollPosition [
	pendingScrollPosition := NoPosition.
	pendingScrollPositionOffset := self class invalidOffset.
	pendingSnapStrategy := BlInfiniteSnapStrategy none
]

{ #category : #layout }
BlInfiniteLinearLayout >> computeExtraLayoutSpace [
	"I am a first step in layout algorithm; by checking children and other variables,
	I find an anchor coordinate and an anchor item position"
	<return: #Point>
	| anExtraSpace anExtraForStart anExtraForEnd |
	
	anExtraForStart := anExtraForEnd := 0.
	
	"Linear layout may decide to layout items for 'extra' pixels to account for scrolling target,
	caching or predictive animations."
	anExtraSpace := self extraLayoutSpace.
	
	" If the previous scroll delta was less than zero, the extra space should be laid out
		at the start. Otherwise, it should be at the end"
	
	layoutState lastScrolledDelta >= 0
		ifTrue: [
			anExtraForStart := 0.
			anExtraForEnd := anExtraSpace ]
		ifFalse: [
			anExtraForStart := anExtraSpace.
			anExtraForEnd := 0 ].
		
	anExtraForStart := anExtraForStart + self orientation startWithPadding.
	anExtraForEnd := anExtraForEnd + self orientation paddingEnd.
	
	(self state isPreLayout and: [
		self hasPendingScrollPosition and: [
			self hasPendingScrollPositionOffset ] ])
		ifTrue: [ 
			"if the child is visible and we are going to move it around, we should layout
			extra items in the opposite direction to make sure new items animate nicely
			instead of just fading in"
			(self childAtPosition: pendingScrollPosition) ifNotNil: [ :anElement |
				| aCurrentOffset anUpcomingOffset |
				aCurrentOffset := 0.
				anUpcomingOffset := 0.
				
				shouldReverseLayout
					ifTrue: [ 
						aCurrentOffset := self orientation endWithPadding - (self orientation decoratedEnd: anElement).
						anUpcomingOffset := aCurrentOffset - pendingScrollPositionOffset ]
					ifFalse: [ 
						aCurrentOffset := (self orientation decoratedStart: anElement) - self orientation startWithPadding.
						anUpcomingOffset := pendingScrollPositionOffset - aCurrentOffset ].
					
					anUpcomingOffset > 0
						ifTrue: [ anExtraForStart := anExtraForStart + anUpcomingOffset ]
						ifFalse: [ anExtraForEnd := anExtraForEnd - anUpcomingOffset ] ] ].
	
	^ anExtraForStart @ anExtraForEnd
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeHorizontalScrollExtent [
	<return: #Number>

	^ self computeScrollExtent
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeHorizontalScrollOffset [
	<return: #Number>

	^ self computeScrollOffset
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeHorizontalScrollRange [
	<return: #Number>

	^ self computeScrollRange
]

{ #category : #'private - scrolling' }
BlInfiniteLinearLayout >> computeScrollExtent [
	<return: #Number>
	| pixelRange pixelExtent |
	pixelRange := self scrollbarEstimatedRangeInPixels.
	pixelRange isZero ifTrue: [ ^ 0 ].
	pixelExtent := pixelRange min: (orientation totalSpace max: 0.0).
	^ smoothScrollbarEnabled
		ifTrue: [ pixelExtent ]
		ifFalse: [ pixelExtent / pixelRange * self scrollbarItemCount ]
]

{ #category : #'private - scrolling' }
BlInfiniteLinearLayout >> computeScrollOffset [
	<return: #Number>
	| scrollDistance hiddenItems |
	self hasChildren ifFalse: [ ^ 0 ].
	scrollDistance := self computeScrollRange - self computeScrollExtent.
	scrollDistance <= 0 ifTrue: [ ^ 0 ].
	hiddenItems := self scrollbarHiddenItems.
	hiddenItems x isZero ifTrue: [ ^ 0 ].
	^ hiddenItems x / (hiddenItems x + hiddenItems y) * scrollDistance
]

{ #category : #'private - scrolling' }
BlInfiniteLinearLayout >> computeScrollRange [
	<return: #Number>
	self hasChildren ifFalse: [ ^ 0 ].
	^ smoothScrollbarEnabled
		ifTrue: [ self scrollbarEstimatedRangeInPixels ]
		ifFalse: [ self scrollbarItemCount ]
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> computeScrollVectorForPosition: aPosition [
	<return: #Point>
	| aFirstChildPos aDirection |
	
	self hasChildren
		ifFalse: [ ^ nil ].
	
	aFirstChildPos := self childPositionOf: (self childAt: 1).
	aDirection := (aPosition < aFirstChildPos) ~= shouldReverseLayout
		ifTrue: [ -1 ]
		ifFalse: [ 1 ].
	
	^ self orientation isHorizontal
		ifTrue: [ aDirection @ 0 ]
		ifFalse: [ 0 @ aDirection ]
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeVerticalScrollExtent [
	<return: #Number>

	^ self computeScrollExtent
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeVerticalScrollOffset [
	<return: #Number>

	^ self computeScrollOffset
]

{ #category : #'scrolling - thumb' }
BlInfiniteLinearLayout >> computeVerticalScrollRange [
	<return: #Number>

	^ self computeScrollRange
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultAnchorInfo [
	^ BlInfiniteLinearLayoutAnchorInfo new
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultAutoMeasure [
	^ true
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultLayoutState [
	"Create an instance of layout state to track layout related information
	furing measurement and layout passes"
	<return: #BlInfiniteLinearLayoutState>

	^ BlInfiniteLinearLayoutState new
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultOrientation [
	^ BlInfiniteVerticalOrientation new
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultReverseLayout [
	^ false
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultSmoothScrollbarEnabled [
	^ true
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultSmoothScroller [
	^ BlInfiniteLinearSmoothScroller new
]

{ #category : #initialization }
BlInfiniteLinearLayout >> defaultStackFromEnd [
	^ false
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> endScrollSeek [
	seekDistance := nil.
	seekItemExtent := nil.
	seekReversed := nil
]

{ #category : #'layout - geometry' }
BlInfiniteLinearLayout >> extraLayoutSpace [
	"Return the amount of extra space that should be laid out by InfiniteLayout.
	By default, I lay out 1 extra page of items while smooth scrolling and 0 otherwise.
	You can override this method to implement your custom layout pre-cache logic.
	Laying out invisible elements will eventually come with performance cost. On the other
	hand, in places like smooth scrolling to an unknown location, this extra content helps
	InfiniteLayout to calculate a much smoother scrolling; which improves user experience.
	You can also use this if you are trying to pre-layout your upcoming elements"
	<return: #Number>

	self state hasTargetScrollPosition
		ifTrue: [ ^ self orientation totalSpace ].

	^ 0
]

{ #category : #layout }
BlInfiniteLinearLayout >> fillLayout: shouldStopOnFocusable [
	<return: #Number>
	| aStart aRemainingSpace aBreak aBoundsUpdater |
	
	aBoundsUpdater := BlElementBoundsUpdater new.

	aStart := layoutState availableSpace.
	"We can only recycle if scrolling offset is set"
	layoutState hasScrollingOffset
		ifTrue: [
			layoutState availableSpace < 0
				ifTrue: [ layoutState scrollingOffset: layoutState scrollingOffset + layoutState availableSpace ]. 
			self recycleChildren ].

	aRemainingSpace := layoutState availableSpace + layoutState extraSpace.
	aBreak := false.
	[ aBreak not and: [
		| isInfinite |
		isInfinite := layoutState isInfinite and: [ self orientation maximumSpace isInfinite ].
		(isInfinite or: [ aRemainingSpace > 0 ]) and: [
			layoutState hasMoreItems: self state ] ] ]
		whileTrue: [ 
			| aResult |
			aResult := self layoutChunkContext: aBoundsUpdater.
			aResult finished
				ifTrue: [ aBreak := true ]
				ifFalse: [ 
					aRemainingSpace := aRemainingSpace + (self fillLayoutChunkResult: aResult).
					"Break if we found focusable element and if we should stop on it"
					aBreak := shouldStopOnFocusable and: [ aResult focusable ] ] ].
	
	"Make sure that class invariant is fulfilled"
	self validateChildrenOrder.
	
	aBoundsUpdater commitChanges.
	
	^ aStart - layoutState availableSpace
]

{ #category : #layout }
BlInfiniteLinearLayout >> fillLayoutChunkResult: aResult [
	| aRemainingSpaceDelta |

	layoutState offset: layoutState offset + (aResult consumedSpace * layoutState layoutDirection multiplier).
	aRemainingSpaceDelta := self fillLayoutConsumeSpace: aResult.
	self fillLayoutResultScroll: aResult.
	
	^ aRemainingSpaceDelta
]

{ #category : #layout }
BlInfiniteLinearLayout >> fillLayoutConsumeSpace: aResult [	
	"Consume the available space if:
		layoutChunk did not request to be ignored
		OR we are laying out scrap children
		OR we are not doing pre-layout"

	^ (aResult ignoreConsumed not or: [
		layoutState hasScrapList or: [ 
			self state isPreLayout not ] ])
		ifTrue: [ 
			layoutState
				availableSpace: layoutState availableSpace - aResult consumedSpace
				in: self.
			"we keep a separate remaining space because availableSpace is important for recycling"
			aResult consumedSpace negated ]
		ifFalse: [ 0 ]
]

{ #category : #layout }
BlInfiniteLinearLayout >> fillLayoutResultScroll: aResult [
	
	layoutState hasScrollingOffset
		ifFalse: [ ^ self ].

	layoutState scrollingOffset: layoutState scrollingOffset + aResult consumedSpace.
	layoutState availableSpace < 0
		ifTrue: [ layoutState scrollingOffset: layoutState scrollingOffset + layoutState availableSpace ].
	
	self recycleChildren
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> findFirstVisibleChildClosestToEndCompletelyVisible: isCompletelyVisible acceptPartiallyVisible: shouldAcceptPartiallyVisible [
	"Convenience method to find the visible child closes to end. Caller should check if it has enough children."
	<return: #BlElement or: nil>
	
	^ shouldReverseLayout
		ifTrue: [
			self
				findVisibleChildFrom: 1
				to: self childrenCount
				completelyVisible: isCompletelyVisible
				acceptPartiallyVisible: shouldAcceptPartiallyVisible ]
		ifFalse: [
			self
				findVisibleChildFrom: self childrenCount
				to: 1
				completelyVisible: isCompletelyVisible
				acceptPartiallyVisible: shouldAcceptPartiallyVisible ]
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> findFirstVisibleChildClosestToStartCompletelyVisible: isCompletelyVisible acceptPartiallyVisible: shouldAcceptPartiallyVisible [
	"Convenience method to find the visible child closes to start. Caller should check if it has enough children."
	<return: #BlElement or: nil>
	
	^ shouldReverseLayout
		ifTrue: [
			self
				findVisibleChildFrom: self childrenCount
				to: 1
				completelyVisible: isCompletelyVisible
				acceptPartiallyVisible: shouldAcceptPartiallyVisible ]
		ifFalse: [
			self
				findVisibleChildFrom: 1
				to: self childrenCount
				completelyVisible: isCompletelyVisible
				acceptPartiallyVisible: shouldAcceptPartiallyVisible ]
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> findVisibleChildFrom: aFromIndex to: aToIndex completelyVisible: isCompletelyVisible acceptPartiallyVisible: shouldAcceptPartiallyVisible [
	"Returns the first child that is visible in the provided index range, i.e. either partially or
	fully visible depending on the arguments provided. Completely invisible children are not acceptable by this method,
	but could be returned using #findOnePartiallyOrCompletelyInvisibleChild"
	<return: #BlElement or: nil>
	| preferredConstraints acceptableConstraints |
	
	preferredConstraints := BlBoundsMatcherConstraints new.
	acceptableConstraints := BlBoundsMatcherConstraints new.
	
	isCompletelyVisible
		ifTrue: [
			preferredConstraints
				addChildStartGreaterThanParentStart;
				addChildStartEqualParentStart;
				addChildEndLessThanParentEnd;
				addChildEndEqualParentEnd ]
		ifFalse: [
			preferredConstraints
				addChildStartLessThanParentEnd;
				addChildEndGreaterThanParentStart ].
			
	shouldAcceptPartiallyVisible
		ifTrue: [
			acceptableConstraints
				addChildStartLessThanParentEnd;
				addChildEndGreaterThanParentStart ].
			
	^ self orientation isHorizontal
		ifTrue: [
			horizontalChildFinder
				preferredConstraints: preferredConstraints;
				acceptableConstraints: acceptableConstraints;
				fromIndex: aFromIndex;
				toIndex: aToIndex;
				detect ]
		ifFalse: [
			verticalChildFinder
				preferredConstraints: preferredConstraints;
				acceptableConstraints: acceptableConstraints;
				fromIndex: aFromIndex;
				toIndex: aToIndex;
				detect ]
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> firstReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState [
	<return: #BlElement or: nil>

	^ self
		referenceChildWithin: (1 to: self childrenCount)
		between: (1 to: self state itemCount)
		recycler: aBlInfiniteRecycler
		state: aBlInfiniteState
]

{ #category : #layout }
BlInfiniteLinearLayout >> fixLayoutEndGap: anOffset offsetChildren: canOffsetChildren [
	| aGap aFixOffset |
	aGap := self orientation endWithPadding - anOffset.
	aGap > 0 ifFalse: [ ^ 0 ].
	(canOffsetChildren not and: [ self shouldKeepEndGapAt: anOffset ])
		ifTrue: [ ^ 0 ].
	aFixOffset := (self scrollBy: aGap negated) negated.
	canOffsetChildren
		ifTrue: [ aGap := self orientation endWithPadding - (anOffset + aFixOffset).
			aGap > 0
				ifTrue: [ self orientation moveChildrenBy: aGap.
					^ aFixOffset + aGap ] ].
	^ aFixOffset
]

{ #category : #layout }
BlInfiniteLinearLayout >> fixLayoutStartGap: anOffset offsetChildren: canOffsetChildren [
	| aStartOffset aGap aFixOffset |
	
	aStartOffset := anOffset.
	aGap := aStartOffset - self orientation startWithPadding.
	aFixOffset := 0.
	
	aGap > 0
		"check if we should fix this gap."
		ifTrue: [ aFixOffset := (self scrollBy: aGap) negated ]
		"nothing to fix, return"
		ifFalse: [ ^ 0 ].
	
	aStartOffset := aStartOffset + aFixOffset.
	
	canOffsetChildren
		ifTrue: [ 
			"re-calculate gap, see if we could fix it"
			aGap := aStartOffset - self orientation startWithPadding.
			aGap > 0
				ifTrue: [
					self orientation moveChildrenBy: aGap negated.
					^ aFixOffset - aGap ] ].
	
	^ aFixOffset
]

{ #category : #testing }
BlInfiniteLinearLayout >> hasPendingScrollPosition [
	<return: #Boolean>
	
	^ pendingScrollPosition ~= NoPosition
]

{ #category : #testing }
BlInfiniteLinearLayout >> hasPendingScrollPositionOffset [
	<return: #Boolean>
	
	^ pendingScrollPositionOffset ~= self class invalidOffset
]

{ #category : #initialization }
BlInfiniteLinearLayout >> initialize [
	super initialize.

	self orientation: self defaultOrientation.
	self reverseLayout: self defaultReverseLayout.
	self stackFromEnd: self defaultStackFromEnd.
	layoutState := self defaultLayoutState.
	anchorInfo := self defaultAnchorInfo.
	smoothScrollbarEnabled := self defaultSmoothScrollbarEnabled.	"Initialize cache inst.vars"
	lastStackFromEnd := false.
	shouldReverseLayout := false.
	self clearPendingScrollPosition
]

{ #category : #testing }
BlInfiniteLinearLayout >> isLayoutRTL [
	<return: #Boolean>
	^ self direction isRightToLeft
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> lastReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState [
	<return: #BlElement or: nil>

	^ self
		referenceChildWithin: (self childrenCount to: 1)
		between: (1 to: self state itemCount)
		recycler: aBlInfiniteRecycler
		state: aBlInfiniteState
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenFill: anExtraSpace [
	"fill towards start, stacking from bottom
	fill towards end, stacking from top"
	<return: #Point>

	^ anchorInfo layoutFromEnd
		ifTrue: [ self layoutChildrenFillFromEnd: anExtraSpace ]
		ifFalse: [ self layoutChildrenFillFromStart: anExtraSpace ]
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenFillFromEnd: anExtraSpace [
	<return: #Point>
	| anExtraForStart anExtraForEnd aStartOffset anEndOffset aFirstElementPosition |

	anExtraForStart := anExtraSpace x.
	anExtraForEnd := anExtraSpace y.
	
	"fill towards start"
	self updateLayoutStateToFillStart: anchorInfo.
	layoutState extraSpace: anExtraForStart.
	self fillLayout: false.
	aStartOffset := layoutState offset.
	aFirstElementPosition := layoutState currentPosition.
	layoutState availableSpace > 0
		ifTrue: [ anExtraForEnd := anExtraForEnd + layoutState availableSpace ].
		
	"fill towards end"
	self updateLayoutStateToFillEnd: anchorInfo.
	layoutState extraSpace: anExtraForEnd.
	layoutState currentPosition: layoutState currentPosition + layoutState itemDirection multiplier.
	self fillLayout: false.
	anEndOffset := layoutState offset.
	layoutState availableSpace > 0
		ifTrue: [ 
			"end could not consume all. add more items towards start"
			anExtraForStart := layoutState availableSpace.
			self updateLayoutStateToFillStart: aFirstElementPosition offset: aStartOffset.
			layoutState extraSpace: anExtraForStart.
			self fillLayout: false.
			aStartOffset := layoutState offset	].
			
	^ aStartOffset @ anEndOffset
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenFillFromStart: anExtraSpace [
	<return: #Point>
	| anExtraForStart anExtraForEnd aStartOffset anEndOffset aLastElementPosition |

	anExtraForStart := anExtraSpace x.
	anExtraForEnd := anExtraSpace y.
	
	"fill towards end"
	self updateLayoutStateToFillEnd: anchorInfo.
	layoutState extraSpace: anExtraForEnd.
	self fillLayout: false.
	anEndOffset := layoutState offset. 
	aLastElementPosition := layoutState currentPosition.
	layoutState availableSpace > 0
		ifTrue: [ anExtraForStart := anExtraForStart + layoutState availableSpace ].
	
	"fill towards start"
	self updateLayoutStateToFillStart: anchorInfo.
	layoutState extraSpace: anExtraForStart.
	layoutState currentPosition: layoutState currentPosition + layoutState itemDirection multiplier.
	self fillLayout: false.
	aStartOffset := layoutState offset.
	layoutState availableSpace > 0
		ifTrue: [ 
			"end could not consume all. add more items towards start"
			anExtraForEnd := layoutState availableSpace.
			self updateLayoutStateToFillEnd: aLastElementPosition offset: anEndOffset.
			layoutState extraSpace: anExtraForEnd.
			self fillLayout: false.
			anEndOffset := layoutState offset	].
			
	^ aStartOffset @ anEndOffset
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenFixGaps: anOffsetSpace [
	"changes may cause gaps on the UI, try to fix them."
	<return: #Point>
	| aStartOffset anEndOffset |
	
	self hasChildren
		ifFalse: [ ^ anOffsetSpace ].

	aStartOffset := anOffsetSpace x.
	anEndOffset := anOffsetSpace y.
	
	"because layout from end may be changed by scroll to position
	we re-calculate it.
	ind which side we should check for gaps."
	
	shouldReverseLayout ~= stackFromEnd
		ifTrue: [ 
			| aFixOffset |
			aFixOffset := self fixLayoutEndGap: anEndOffset offsetChildren: true.
			aStartOffset := aStartOffset + aFixOffset.
			anEndOffset := anEndOffset + aFixOffset.
			aFixOffset := self fixLayoutStartGap: aStartOffset offsetChildren: false.
			aStartOffset := aStartOffset + aFixOffset.
			anEndOffset := anEndOffset + aFixOffset ]
		ifFalse: [ 
			| aFixOffset |
			aFixOffset := self fixLayoutStartGap: aStartOffset offsetChildren: true.
			aStartOffset := aStartOffset + aFixOffset.
			anEndOffset := anEndOffset + aFixOffset.
			aFixOffset := self fixLayoutEndGap: anEndOffset offsetChildren: false.
			aStartOffset := aStartOffset + aFixOffset.
			anEndOffset := anEndOffset + aFixOffset ].
	
	^ aStartOffset @ anEndOffset
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenForPredictiveAnimations: anOffsetSpace [
	| aStartOffset anEndOffset aScrapExtraStart aScrapExtraEnd aFirstChildPosition |
	
	"If there are scrap children that we did not layout, we need to find where they did go
	and layout them accordingly so that animations can work as expected.
	This case may happen if new elements are added or an existing element expands and pushes
	another element out of bounds."

	(self state willRunPredictiveAnimations and: [
		self hasChildren and: [ 
			self state isPreLayout not and: [ 
				self supportsPredictiveItemAnimations ] ] ])
		ifFalse: [ ^ self ].

	"to make the logic simpler, we calculate the size of children and use fill."
	aStartOffset := anOffsetSpace x.
	anEndOffset := anOffsetSpace y.
	aScrapExtraStart := aScrapExtraEnd := 0.
	aFirstChildPosition := self childPositionOf: (self childAt: 1).
	self recycler attachedScrap
		select: [ :anElementHolder | anElementHolder isRemoved not ]
		thenDo: [ :anElementHolder |
			| aPosition aLayoutDirection |
			aPosition := anElementHolder layoutPosition.
			aLayoutDirection := (aPosition < aFirstChildPosition) ~= shouldReverseLayout
				ifTrue: [ BlInfiniteLinearLayoutDirection start ]
				ifFalse: [ BlInfiniteLinearLayoutDirection end ].
			aLayoutDirection isStart
				ifTrue: [ aScrapExtraStart := aScrapExtraStart + (self orientation decoratedMeasurement: anElementHolder itemElement) ]
				ifFalse: [ aScrapExtraEnd := aScrapExtraEnd + (self orientation decoratedMeasurement: anElementHolder itemElement) ] ].
	
	layoutState scrapList: self recycler attachedScrap.
	
	aScrapExtraStart > 0
		ifTrue: [ 
			| anAnchorElement |
			anAnchorElement := self childClosestToStart.
			self updateLayoutStateToFillStart: (self childPositionOf: anAnchorElement) offset: aStartOffset.
			layoutState extraSpace: aScrapExtraStart.
			layoutState availableSpace: 0 in: self.
			layoutState assignPositionFromScrapList.
			self fillLayout: false ].
	
	aScrapExtraEnd > 0
		ifTrue: [ 
			| anAnchorElement |
			anAnchorElement := self childClosestToEnd.
			self updateLayoutStateToFillEnd: (self childPositionOf: anAnchorElement) offset: anEndOffset.
			layoutState extraSpace: aScrapExtraEnd.
			layoutState availableSpace: 0 in: self.
			layoutState assignPositionFromScrapList.
			self fillLayout: false ].

	layoutState clearScrapList
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChildrenIn: aBlInfiniteRecycler state: aBlInfiniteState [
	"layout algorithm:
  			1) by checking children and other variables, find an anchor coordinate and an anchor item position.
			2) fill towards start, stacking from bottom
			3) fill towards end, stacking from top
			4) scroll to fulfill requirements like stack from bottom.
				create layout state"

	| anExtraSpace anOffsetSpace |
	(self hasPendingScrollPosition and: [ aBlInfiniteState itemCount isZero ])
		ifTrue: [ ^ self removeAndRecycleAllChildrenIn: aBlInfiniteRecycler ].

	layoutState allowRecycling: false.	"resolve layout direction"
	self resolveShouldLayoutReverse.	"prepare and update anchor"
	self
		prepareAnchorInfo: anchorInfo
		recycler: aBlInfiniteRecycler
		state: aBlInfiniteState.	"Initialize anchor and compute position + coordinate"
	anExtraSpace := self computeExtraLayoutSpace.

	self detachAndScrapAttachedChildren.
	layoutState isInfinite: self resolveIsInfinite.
	layoutState isPreLayout: self state isPreLayout.

	anOffsetSpace := self layoutChildrenFill: anExtraSpace.
	anOffsetSpace := self layoutChildrenFixGaps: anOffsetSpace.
	anOffsetSpace := self alignPendingScrollIn: anOffsetSpace.
	self layoutChildrenForPredictiveAnimations: anOffsetSpace.

	self state isPreLayout
		ifTrue: [ anchorInfo reset ]
		ifFalse: [ self orientation layoutCompleted ].

	lastStackFromEnd := stackFromEnd.
	self validateChildrenOrder
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChunkAdd [
	<return: #BlElement>
	| anElement |

	BlFrameTelemetry
		timeSync: [ 'Get next element' ]
		during: [ anElement := layoutState nextElement: self recycler in: infiniteElement ].

	self
		assert: [ anElement isNotNil ]
		description: [ 'Next element can not be nil if we have items to display' ].
	
	BlFrameTelemetry
		timeSync: [ 'Add {1} as child' format: { anElement } ]
		during: [
			layoutState hasScrapList
				ifFalse: [ (shouldReverseLayout = layoutState isLayoutStartDirection)
					"add child as last"
					ifTrue: [ self addChild: anElement ]
					"add child as first"
					ifFalse: [ self addChild: anElement at: 1 ] ]
				ifTrue: [ (shouldReverseLayout = layoutState isLayoutStartDirection)
					"add child as last"
					ifTrue: [ self addDisappearingChild: anElement ]
					"add child as first"
					ifFalse: [ self addDisappearingChild: anElement at: 1 ] ] ].

	(infiniteElement isAttachedToSceneGraph and: [ infiniteElement space notNil ])
		ifTrue: [ 
			(infiniteElement space needsStyleComputation: anElement)
				ifTrue: [
					BlFrameTelemetry
						timeSync: [ 'Compute chunk style {1}' format: { anElement } ]
						during: [
							anElement ignoreRequestLayoutDuring: [
								infiniteElement space doStyle: anElement ] ] ] ].

	"we should check if an element is attached to the scene graph again, because styles may remove it from the space"
	(infiniteElement isAttachedToSceneGraph and: [ infiniteElement space notNil ])
		ifTrue: [ 
			self flag: #TODO.
			"revisit needsPropertiesComputation:"
			((infiniteElement space canComputeProperties: anElement) and: [ true"infiniteElement space needsPropertiesComputation: anElement" ])
				ifTrue: [
					BlFrameTelemetry
						timeSync: [ 'Compute chunk properties {1}' format: { anElement } ]
						during: [
							infiniteElement ignoreRequestLayoutDuring: [
								infiniteElement space doComputePropertiesOf: { anElement } ] ] ] ].

	BlFrameTelemetry
		timeSync: [ 'Notify chunk added {1}' format: { anElement } ]
		during: [ self notifyChunkAdded: anElement ].

	^ anElement
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChunkContext: aBlElementBoundsUpdateContext [
	<return: #BlInfiniteLinearLayoutChunkResult>
	| aResult anElement anElementBounds anInfiniteConstraints |
	
	aResult := BlInfiniteLinearLayoutChunkResult new.

	(layoutState hasMoreItems: self state)
		ifFalse: [ ^ aResult finished: true ].

	BlFrameTelemetry
		timeSync: [ 'Chunk add ', self class name ]
		during: [ anElement := self layoutChunkAdd ].

	BlFrameTelemetry
		timeSync: [ 'Chunk measure ', anElement class name ]
		during: [ anElementBounds := self layoutChunkMeasure: anElement result: aResult. ].
	
	"We calculate everything with Element's bounding box (which includes decor and margins)
	To calculate correct layout position, we subtract margins."
	BlFrameTelemetry
		timeSync: [ 'Chunk layout ', anElement class name ]
		during: [ self layoutDecoratedWithMargins: anElement in: anElementBounds context: aBlElementBoundsUpdateContext ].
	
	anInfiniteConstraints := anElement constraints infinite.
	"Consume the available space if the element is not removed OR changed"
	(anInfiniteConstraints isItemRemoved or: [ anInfiniteConstraints isItemChanged ])
		ifTrue: [ aResult ignoreConsumed: true ].

	aResult focusable: anElement isFocusable.
	^ aResult
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChunkMeasure: anElement result: aResult [
	<return: #Rectangle>

	self measureChildWithMargins: anElement widthUsed: 0 heightUsed: 0.
	aResult consumedSpace: (self orientation decoratedMeasurement: anElement).
	
	^ self orientation isVertical
		ifTrue: [ self layoutChunkMeasureVertical: anElement result: aResult ]
		ifFalse: [ self layoutChunkMeasureHorizontal: anElement result: aResult ]
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChunkMeasureHorizontal: anElement result: aResult [
	<return: #Rectangle>
	| aLeft aTop aRight aBottom |
	
	aTop := self paddingTop.
	aBottom := aTop + (self orientation decoratedMeasurementInOther: anElement).
	
	layoutState isLayoutStartDirection
		ifTrue: [ 
			aRight := layoutState offset.
			aLeft := layoutState offset - aResult consumedSpace ]
		ifFalse: [
			aLeft := layoutState offset.
			aRight := layoutState offset + aResult consumedSpace].

	^ (aLeft @ aTop) corner: (aRight @ aBottom)
		
	
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutChunkMeasureVertical: anElement result: aResult [
	<return: #Rectangle>
	| aLeft aTop aRight aBottom |
	
	self isLayoutRTL
		ifTrue: [ 
			aRight := self width - self paddingRight.
			aLeft := aRight - (self orientation decoratedMeasurementInOther: anElement) ]
		ifFalse: [ 
			aLeft := self paddingLeft.
			aRight := aLeft + (self orientation decoratedMeasurementInOther: anElement) ].
	
	layoutState isLayoutStartDirection
		ifTrue: [ 
			aBottom := layoutState offset.
			aTop := aBottom - aResult consumedSpace ]
		ifFalse: [ 
			aTop := layoutState offset.
			aBottom := aTop + aResult consumedSpace ].

	^ (aLeft @ aTop) corner: (aRight @ aBottom)
]

{ #category : #layout }
BlInfiniteLinearLayout >> layoutCompleted [
	super layoutCompleted.

	(infiniteElement notNil and: [ infiniteElement bounds extent > (0 @ 0) ])
		ifTrue: [ self clearPendingScrollPosition ].

	anchorInfo reset
]

{ #category : #orientation }
BlInfiniteLinearLayout >> mouseWheelEvent: anEvent [
	"${method:BlInfiniteMouseScrollOrientationLimitedListener>>#mouseWheelEvent:}$
	dispatches mouse wheel event processing to layouts. Layouts decides whether and how to scroll items."
	self orientation mouseWheelEvent: anEvent
]

{ #category : #'layout - notifying' }
BlInfiniteLinearLayout >> notifyAvailableSpaceChanged: aNumber [
	self announcer announce: (BlInfiniteLinearLayoutAvailableSpaceChanged new availableSpace: aNumber)
]

{ #category : #'layout - notifying' }
BlInfiniteLinearLayout >> notifyChunkAdded: anElement [
	self announcer announce: (BlInfiniteLinearLayoutChunkAdded new element: anElement)
]

{ #category : #'layout - hooks' }
BlInfiniteLinearLayout >> onAnchorReady: anAnchorInfo firstLayoutItemDirection: aBlInfiniteLinearLayoutItemDirection [
	"Is called when Anchor position is decided.
	Extending class can setup accordingly or even update anchor info if necessary."
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> onItemsChanged [
	scrollbarExtentEstimate := nil
]

{ #category : #hooks }
BlInfiniteLinearLayout >> onViewportExtentChanged [
	scrollbarExtentEstimate := nil
]

{ #category : #accessing }
BlInfiniteLinearLayout >> orientation [
	<return: #BlInfiniteLayoutOrientation>

	^ orientation
]

{ #category : #accessing }
BlInfiniteLinearLayout >> orientation: anInfiniteLayoutOrientation [
	"Sets the orientation of the layout. 
	I will do my best to keep scroll position."

	self
		assert: [ anInfiniteLayoutOrientation isNotNil ]
		description: [ 'Orientation must not be nil' ].

	self assertNotInLayoutOrScroll.	"Clean state of previous orientation"
	orientation ifNotNil: [ :v | v reset ].

	orientation := anInfiniteLayoutOrientation.
	orientation reset.
	orientation layout: self.
	scrollbarExtentEstimate := nil.

	self requestLayout
]

{ #category : #accessing }
BlInfiniteLinearLayout >> pendingSnapStrategy [
	^ pendingSnapStrategy ifNil: [ pendingSnapStrategy := BlInfiniteSnapStrategy none ]
]

{ #category : #'private - layout anchor' }
BlInfiniteLinearLayout >> prepareAnchorInfo: anAnchorInfo recycler: aBlInfiniteRecycler state: aBlInfiniteState [
	"I update anchor position and coordinate if this information is not valid"
	| aFirstLayoutItemDirection |

	(anAnchorInfo isValid not
		or: [ self hasPendingScrollPosition ])
			ifTrue: [ 
				anAnchorInfo reset.
				anAnchorInfo layoutFromEnd: shouldReverseLayout ~= stackFromEnd.
				"calculate anchor position and coordinate"
				self updateAnchorInfo: anAnchorInfo recycler: aBlInfiniteRecycler state: aBlInfiniteState.
				anAnchorInfo isValid: true	].

	aFirstLayoutItemDirection := (anAnchorInfo layoutFromEnd
		ifTrue: [ shouldReverseLayout
			ifTrue: [ BlInfiniteLinearLayoutItemDirection tail ]
			ifFalse: [ BlInfiniteLinearLayoutItemDirection head ] ]
		ifFalse: [ shouldReverseLayout
			ifTrue: [ BlInfiniteLinearLayoutItemDirection head ]
			ifFalse: [ BlInfiniteLinearLayoutItemDirection tail ] ]).
	
	
	self onAnchorReady: anAnchorInfo firstLayoutItemDirection: aFirstLayoutItemDirection
]

{ #category : #'private - recycling' }
BlInfiniteLinearLayout >> recycleChildren [
	"Recycle children depending on current layout direction"
		
	(layoutState allowRecycling not or: [
		layoutState isInfinite ])
			ifTrue: [ ^ self ].

	layoutState isLayoutStartDirection
		ifTrue: [ self recycleChildrenFromEnd: layoutState scrollingOffset ]
		ifFalse: [ self recycleChildrenFromStart: layoutState scrollingOffset ]
]

{ #category : #'private - recycling' }
BlInfiniteLinearLayout >> recycleChildrenFromEnd: anOffset [
	"Recycle elements that went out of bounds after scrolling towards the start of the layout.
	Checks both layout position and visible position to guarantee that the element is not visible"
	| aLimit aChildCount aStep aStart anEnd |

	anOffset < 0
		ifTrue: [ ^ self ].
		
	self
		assert: [ anOffset >= 0 ]
		description: 'anOffset must not be negative'.
	
	aLimit := self orientation end - anOffset.
	aChildCount := self childrenCount.
	aChildCount isZero
		ifTrue: [ ^ self ].

	aStep := shouldReverseLayout
		ifTrue: [ 1 ]
		ifFalse: [ -1 ].
	
	aStart := shouldReverseLayout
		ifTrue: [ 1 ]
		ifFalse: [ aChildCount ].
	
	anEnd := shouldReverseLayout
		ifTrue: [ aChildCount ]
		ifFalse: [ 1 ].
	
	aStart to: anEnd by: aStep do: [ :anIndex |
		| anElement |
		anElement := self childAt: anIndex.
		((self orientation decoratedStart: anElement) < aLimit
			or: [ (self orientation decoratedStartInParent: anElement) < aLimit ])
				"stop here"
				ifTrue: [
					^ self recycleChildrenWithin: (aStart to: anIndex + 1) inversed ] ]
]

{ #category : #'private - recycling' }
BlInfiniteLinearLayout >> recycleChildrenFromStart: anOffset [
	"Recycle elements that went out of bounds after scrolling towards the end of the layout.
	Checks both layout position and visible position to guarantee that the element is not visible"
	| aLimit aChildCount aStep aStart anEnd |
	
	anOffset < 0
		ifTrue: [ ^ self ].
	
	self
		assert: [ anOffset >= 0 ]
		description: 'anOffset must not be negative'.
	
	aLimit := anOffset.
	aChildCount := self childrenCount.
	aChildCount isZero
		ifTrue: [ ^ self ].
	
	aStep := shouldReverseLayout
		ifTrue: [ -1 ]
		ifFalse: [ 1 ].
	
	aStart := shouldReverseLayout
		ifTrue: [ aChildCount ]
		ifFalse: [ 1 ].
	
	anEnd := shouldReverseLayout
		ifTrue: [ 1 ]
		ifFalse: [ aChildCount ].
	
	aStart to: anEnd by: aStep do: [ :anIndex |
		| anElement |
		anElement := self childAt: anIndex.
		((self orientation decoratedEnd: anElement) > aLimit
			or: [ (self orientation decoratedEndInParent: anElement) > aLimit ])
				"stop here"
				ifTrue: [ ^ self recycleChildrenWithin: (anIndex - 1 to: aStart) inversed ] ]
]

{ #category : #'private - recycling' }
BlInfiniteLinearLayout >> recycleChildrenWithin: anInterval [
	"Recycle all children within given interval"
	
	anInterval reverseDo: [ :anIndex |
		self removeAndRecycleChildAt: anIndex ]
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> referenceChildClosestToEndIn: aBlInfiniteRecycler state: aBlInfiniteState [
	"Among the children that are suitable to be considered as an anchor child,
	return the one closest to the end of the layout"
	<return: #BlElement or: nil>

	^ shouldReverseLayout
		ifTrue: [	self firstReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState ]
		ifFalse: [ self lastReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState ]
]

{ #category : #'private - children' }
BlInfiniteLinearLayout >> referenceChildClosestToStartIn: aBlInfiniteRecycler state: aBlInfiniteState [
	"Among the children that are suitable to be considered as an anchor child,
	return the one closest to the start of the layout"
	<return: #BlElement or: nil>

	^ shouldReverseLayout
		ifTrue: [	self lastReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState ]
		ifFalse: [ self firstReferenceChildIn: aBlInfiniteRecycler state: aBlInfiniteState ]
]

{ #category : #'children - accessing' }
BlInfiniteLinearLayout >> referenceChildWithin: anIndexInterval between: aPositionInterval recycler: aBlInfiniteRecycler state: aBlInfiniteState [
	"Return a child that is suitable to be considered as an anchor child.
	Due to ambiguous data source updates or children being removed, some children's positions may be invalid.
	I am a best effort to find a position within data source bounds if possible.
	I also prioritize children that are within the visible bounds"
	<return: #BlElement or: nil>
	| anInvalidElement anOutOfBoundsElement aStart anEnd aStep |

	anInvalidElement := nil.
	anOutOfBoundsElement := nil.
	aStart := self orientation startWithPadding.
	anEnd := self orientation endWithPadding.
	aStep := (anIndexInterval last > anIndexInterval first)
		ifTrue: [ 1 ]
		ifFalse: [ -1 ].
	
	anIndexInterval first to: anIndexInterval last by: aStep do: [ :anIndex |
		| anElement aPosition |
		anElement := self childAt: anIndex.
		aPosition := self childPositionOf: anElement.
		(aPosition between: aPositionInterval first and: aPositionInterval last)
			ifTrue: [ 
				anElement constraints infinite isItemRemoved
					"removed item, least preferred"
					ifTrue: [ anInvalidElement ifNil: [ anInvalidElement := anElement ] ]
					ifFalse: [
						((self orientation decoratedStart: anElement) >= anEnd or: [ 
							(self orientation decoratedEnd: anElement) < aStart ])
								"item is not visible, less preferred"
								ifTrue: [ anOutOfBoundsElement ifNil: [ anOutOfBoundsElement := anElement ] ]
								"exactly what we want"
								ifFalse: [ ^ anElement ] ] ] ].
	
	^ anOutOfBoundsElement ifNil: [ anInvalidElement ]
]

{ #category : #'private - computations' }
BlInfiniteLinearLayout >> resolveIsInfinite [
	"Return true if we should add children infinitely until we run out of items in data source or hit maxHeight/ maxWidth"
	<return: #Boolean>

	^ self orientation measurementSpec isUnspecified
		and: [ self orientation end isZero ]
]

{ #category : #'private - computations' }
BlInfiniteLinearLayout >> resolveShouldLayoutReverse [
	"Calculates the element layout order. (e.g. from end to start or start to end)
	RTL layout support is applied automatically.
	So if layout is RTL and #shouldReverseLayout is true, elements will be laid out starting from left."
	<return: #Boolean>

	shouldReverseLayout := (self orientation isVertical or: [ self isLayoutRTL not ])
		ifTrue: [ reverseLayout ]
		ifFalse: [ reverseLayout not ].

	^ shouldReverseLayout
]

{ #category : #accessing }
BlInfiniteLinearLayout >> reverseLayout: aBoolean [
	"Used to reverse item traversal and layout order.
	This behaves similar to the layout change for RTL elements. When set to true, first item is
	laid out at the end of the UI, second item is laid out before it etc"

	self assertNotInLayoutOrScroll.
	
	reverseLayout = aBoolean
		ifTrue: [ ^ self ].
		
	reverseLayout := aBoolean.
	self requestLayout
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollBy: aNumber [
	<return: #Number>
	| aLayoutDirection anAbsoluteDelta aConsumedSpace aScrolledDistance |

	(self hasChildren not or: [ aNumber isZero ])
		ifTrue: [ ^ 0 ].

	layoutState allowRecycling: true.
	aLayoutDirection := aNumber > 0
		ifTrue: [ BlInfiniteLinearLayoutDirection end ]
		ifFalse: [ BlInfiniteLinearLayoutDirection start ].
	anAbsoluteDelta := aNumber abs.

	self
		updateLayoutState: aLayoutDirection
		requiredSpace: anAbsoluteDelta
		canUseExistingSpace: true.
	
	aConsumedSpace := layoutState scrollingOffset + (self fillLayout: false).
	aConsumedSpace < 0
		"Don't have any more elements to scroll"
		ifTrue: [ ^ 0 ].

	aScrolledDistance := anAbsoluteDelta > aConsumedSpace
		ifTrue: [ aLayoutDirection multiplier * aConsumedSpace ]
		ifFalse: [ aNumber ].
	
	self orientation moveChildrenBy: aScrolledDistance negated.
	layoutState lastScrolledDelta: aScrolledDistance.

	^ aScrolledDistance
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollHorizontallyBy: aNumber [
	"@see BlInfiniteLayout>>#scrollHorizontallyBy:"
	<return: #Number>
	
	self orientation isVertical
		ifTrue: [ ^ 0 ].
		
	^ self scrollBy: aNumber
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollToPosition: aPositionInDataSource [
	"Scroll the InfiniteELement to make the datasource position visible.
	Note: scroll position change will not be reflected until the next layout cycle (space pulse)"

	pendingSnapStrategy := BlInfiniteSnapStrategy none.
	pendingScrollPosition := aPositionInDataSource.
	pendingScrollPositionOffset := self class invalidOffset.

	self requestLayout
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollToPosition: aPositionInDataSource offset: anOffset [
	"Scroll the InfiniteELement to make the datasource position visible with the given offset from resolved layout start.
	For example, if layout is ===vertical=== and ===stackFromEnd=== is true,
	sending ===scrollToPosition: 10 offset: 20=== will layout such that 10th item's
	bottom is 20 pixels above the InfiniteElement's bottom.
	Note: scroll position change will not be reflected until the next layout cycle (space pulse)"

	pendingSnapStrategy := BlInfiniteSnapStrategy none.
	pendingScrollPosition := aPositionInDataSource.
	pendingScrollPositionOffset := anOffset.

	self requestLayout
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollToPosition: aPosition snap: aSnapStrategy smooth: shouldAnimate [
	(shouldAnimate and: [ self hasChildren ])
		ifTrue: [ ^ self
				startSmoothScroll: (BlInfinitePositionRevealScroller new
						targetPosition: aPosition;
						snapStrategy: aSnapStrategy;
						yourself) ].

	pendingScrollPosition := aPosition.
	pendingScrollPositionOffset := self class invalidOffset.
	pendingSnapStrategy := aSnapStrategy.
	self requestLayout
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> scrollVerticallyBy: aNumber [
	"@see BlInfiniteLayout>>#scrollVerticallyBy:"
	<return: #Number>
	
	self orientation isHorizontal
		ifTrue: [ ^ 0 ].

	^ self scrollBy: aNumber
]

{ #category : #private }
BlInfiniteLinearLayout >> scrollbarContentFitsFrom: firstChild to: lastChild [
	| itemCount firstPosition lastPosition |
	itemCount := self scrollbarItemCount.
	firstPosition := shouldReverseLayout ifTrue: [ itemCount ] ifFalse: [ 1 ].
	lastPosition := shouldReverseLayout ifTrue: [ 1 ] ifFalse: [ itemCount ].
	^ (self childPositionOf: firstChild) = firstPosition
		and: [ (self childPositionOf: lastChild) = lastPosition
				and: [ (orientation decoratedStart: firstChild) >= orientation startWithPadding
						and: [ (orientation decoratedEnd: lastChild) <= orientation endWithPadding ] ] ]
]

{ #category : #private }
BlInfiniteLinearLayout >> scrollbarEstimatedRangeInPixels [
	| layoutStateForEstimate itemCount firstChild lastChild availableSpace cachedItemExtent cachedRange itemExtent |
	self hasChildren ifFalse: [ ^ 0.0 ].
	layoutStateForEstimate := self state.
	itemCount := self scrollbarItemCount.
	itemCount isZero ifTrue: [ ^ 0.0 ].
	firstChild := self childClosestToStart.
	lastChild := self childClosestToEnd.
	(firstChild isNil or: [ lastChild isNil ]) ifTrue: [ ^ 0.0 ].
	availableSpace := orientation totalSpace max: 0.0.
	(self scrollbarContentFitsFrom: firstChild to: lastChild)
		ifTrue: [ (layoutStateForEstimate isPreLayout or: [ layoutStateForEstimate isMeasuring ])
				ifFalse: [ scrollbarExtentEstimate := nil ].
			^ ((orientation decoratedEnd: lastChild)
				- (orientation decoratedStart: firstChild) max: 0.0) min: availableSpace ].
	cachedItemExtent := scrollbarExtentEstimate.
	cachedItemExtent
		ifNotNil: [ cachedRange := cachedItemExtent * itemCount.
			cachedRange > availableSpace ifTrue: [ ^ cachedRange asFloat ] ].
	itemExtent := self scrollbarVisibleItemExtent
			max: (availableSpace + 1.0) / itemCount.
	(layoutStateForEstimate isPreLayout or: [ layoutStateForEstimate isMeasuring ])
		ifFalse: [ scrollbarExtentEstimate := itemExtent ].
	^ (itemExtent * itemCount) asFloat
]

{ #category : #accessing }
BlInfiniteLinearLayout >> scrollbarExtentEstimate [
	^ scrollbarExtentEstimate
]

{ #category : #private }
BlInfiniteLinearLayout >> scrollbarFractionOf: anElement clippedBy: aClippedExtent [
	| itemExtent |
	itemExtent := (orientation decoratedEnd: anElement)
			- (orientation decoratedStart: anElement).
	itemExtent <= 0 ifTrue: [ ^ 0.0 ].
	^ (aClippedExtent / itemExtent max: 0.0) min: 1.0
]

{ #category : #private }
BlInfiniteLinearLayout >> scrollbarHiddenItems [
	| firstChild lastChild firstPosition lastPosition itemCount before after clippedStart clippedEnd |
	self hasChildren ifFalse: [ ^ 0.0 @ 0.0 ].
	firstChild := self
			findFirstVisibleChildClosestToStartCompletelyVisible: false
			acceptPartiallyVisible: true.
	lastChild := self
			findFirstVisibleChildClosestToEndCompletelyVisible: false
			acceptPartiallyVisible: true.
	(firstChild isNil or: [ lastChild isNil ]) ifTrue: [ ^ 0.0 @ 0.0 ].
	firstPosition := self childPositionOf: firstChild.
	lastPosition := self childPositionOf: lastChild.
	itemCount := self scrollbarItemCount.
	before := shouldReverseLayout
			ifTrue: [ itemCount - firstPosition ]
			ifFalse: [ firstPosition - 1 ].
	after := shouldReverseLayout
			ifTrue: [ lastPosition - 1 ]
			ifFalse: [ itemCount - lastPosition ].
	clippedStart := orientation startWithPadding
			- (orientation decoratedStart: firstChild).
	clippedEnd := (orientation decoratedEnd: lastChild)
			- orientation endWithPadding.
	^ ((before max: 0)
		+ (self scrollbarFractionOf: firstChild clippedBy: clippedStart))
		@ ((after max: 0) + (self scrollbarFractionOf: lastChild clippedBy: clippedEnd))
]

{ #category : #'private - scrolling' }
BlInfiniteLinearLayout >> scrollbarItemCount [
	| layoutItemCount |
	layoutItemCount := self state itemCount.
	self state isPreLayout ifTrue: [ ^ layoutItemCount ].
	^ layoutItemCount max: infiniteElement dataSource scrollbarItemCount
]

{ #category : #private }
BlInfiniteLinearLayout >> scrollbarVisibleItemExtent [
	| firstChild lastChild itemCount contentExtent |
	firstChild := self
			findFirstVisibleChildClosestToStartCompletelyVisible: false
			acceptPartiallyVisible: true.
	lastChild := self
			findFirstVisibleChildClosestToEndCompletelyVisible: false
			acceptPartiallyVisible: true.
	(firstChild isNil or: [ lastChild isNil ]) ifTrue: [ ^ 0.0 ].
	itemCount := ((self childPositionOf: firstChild)
			- (self childPositionOf: lastChild)) abs + 1.
	contentExtent := (orientation decoratedEnd: lastChild)
			- (orientation decoratedStart: firstChild).
	^ contentExtent / itemCount
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> seekToFraction: aFraction [
	| fraction currentItemCount itemOffset precedingItems itemPosition target itemExtent |
	seekItemExtent ifNil: [ ^ self ].
	currentItemCount := infiniteElement dataSource itemCount.
	currentItemCount isZero ifTrue: [ ^ self ].
	fraction := (aFraction max: 0.0) min: 1.0.
	seekReversed ifTrue: [ fraction := 1.0 - fraction ].
	fraction = 1.0
		ifTrue: [ ^ infiniteElement scrollToPosition: currentItemCount offset: 0 ].
	itemOffset := fraction * seekDistance / seekItemExtent.
	precedingItems := itemOffset floor.
	precedingItems >= currentItemCount
		ifTrue: [ ^ infiniteElement scrollToPosition: currentItemCount offset: 0 ].
	itemPosition := precedingItems + 1.
	target := self childAtPosition: itemPosition.
	itemExtent := target
			ifNil: [ seekItemExtent ]
			ifNotNil: [ (orientation decoratedEnd: target) - (orientation decoratedStart: target) ].
	infiniteElement
		scrollToPosition: itemPosition
		offset: ((itemOffset - precedingItems) * itemExtent) negated
]

{ #category : #'private - layout' }
BlInfiniteLinearLayout >> shouldKeepEndGapAt: anEndOffset [
	self allowsEndGap ifFalse: [ ^ false ].
	(self hasPendingScrollPosition or: [ self state hasTargetScrollPosition ])
		ifTrue: [ ^ false ].
	self state didStructureChange ifTrue: [ ^ false ].
	^ self orientation totalSpaceChange isZero
		and: [ anEndOffset > self orientation startWithPadding ]
]

{ #category : #testing }
BlInfiniteLinearLayout >> shouldMeasureTwice [
	^ self heightSpec isExact not and: [ 
		self widthSpec isExact not and: [ 
			self hasFlexibleChildInBothOrientations ] ]
]

{ #category : #testing }
BlInfiniteLinearLayout >> shouldReverseLayout [
	"Return true if elements are laid out from the opposite direction of the layout,
	false otherwise"
	<return: #Boolean>

	^ reverseLayout
]

{ #category : #testing }
BlInfiniteLinearLayout >> shouldStackFromEnd [
	"Return if the list should fill its content starting from the bottom of the infinite element, false otherwise"
	<return: #Boolean>

	^ stackFromEnd
]

{ #category : #scrolling }
BlInfiniteLinearLayout >> smoothScrollToPosition: aPosition [
	| aSmoothScroller |
	
	aSmoothScroller := self defaultSmoothScroller.
	aSmoothScroller targetPosition: aPosition.
	self startSmoothScroll: aSmoothScroller
]

{ #category : #accessing }
BlInfiniteLinearLayout >> stackFromEnd: aBoolean [
	"When stack from bottom is set to true, the list fills its content starting from the bottom of the infinite element"
	self assertNotInLayoutOrScroll.

	stackFromEnd = aBoolean
		ifTrue: [ ^ self ].
	
	stackFromEnd := aBoolean.
	self requestLayout
]

{ #category : #'layout - anchor' }
BlInfiniteLinearLayout >> updateAnchor: anAnchorInfo fromChild: anElement [
	| anElementSize aStartGap anEndGap |
	
	self
		assert: [ anElement isNotNil ]
		description: [ 'Can not update anchor info from nil element' ].

	anElementSize := self orientation decoratedMeasurement: anElement.
	anElementSize > self orientation totalSpace
		ifTrue: [ 
			"item does not fit. fix depending on layout direction"
			anAnchorInfo assignCoordinateFromPaddingIn: self.
			^ self ].
	
	aStartGap := (self orientation decoratedStart: anElement) - self orientation startWithPadding.
	aStartGap < 0
		ifTrue: [ 
			anAnchorInfo coordinate: self orientation startWithPadding.
			anAnchorInfo layoutFromEnd: false.
			^ self ].
		
	anEndGap := self orientation endWithPadding - (self orientation decoratedEnd: anElement).
	anEndGap < 0
		ifTrue: [ 
			anAnchorInfo coordinate: self orientation endWithPadding.
			anAnchorInfo layoutFromEnd: true.
			^ self ].
	
	anAnchorInfo coordinate: (anAnchorInfo layoutFromEnd
		ifTrue: [ (self orientation decoratedEnd: anElement) + self orientation totalSpaceChange ]
		ifFalse: [ self orientation decoratedStart: anElement ])
]

{ #category : #'layout - anchor' }
BlInfiniteLinearLayout >> updateAnchor: anAnchorInfo fromReferenceChild: anElement [
	
	anAnchorInfo assignFromElement: anElement in: self.
	"If all visible elements are removed in 1 pass, reference child might be out of bounds.
	If that is the case, offset it back to 0 so that we use these pre-layout children."
	(self state isPreLayout not and: [ self supportsPredictiveItemAnimations ])
		ifTrue: [ 
			| isNotVisible | 
			"validate reference element is at least partially visible. if not, offset it to start"
			isNotVisible := (self orientation decoratedStart: anElement) >= self orientation endWithPadding or: [ 
				(self orientation decoratedEnd: anElement) < self orientation startWithPadding ].
			isNotVisible
				ifTrue: [ 
					anAnchorInfo coordinate: (anAnchorInfo layoutFromEnd
						ifTrue: [ self orientation endWithPadding ]
						ifFalse: [ self orientation startWithPadding ]) ] ]
]

{ #category : #'private - layout anchor' }
BlInfiniteLinearLayout >> updateAnchorFromChildren: anAnchorInfo recycler: aBlInfiniteRecycler state: aBlInfiniteState [
	"Finds an anchor child from existing children.
	Most of the time, this is the element closest to start or end that has a valid position (e.g. not removed).
	If a child has focus, it is given priority"
	<return: #Boolean>
	| aFocusedElement aReferenceElement |
	
	self hasChildren
		ifFalse: [ ^ false ].

	aFocusedElement := self focusedChild.
	(aFocusedElement isNotNil and: [
		anAnchorInfo isElementValidAsAnchor: aFocusedElement state: aBlInfiniteState ])
			ifTrue: [
				anAnchorInfo assignFromElementAndKeepVisible: aFocusedElement in: self.
				^ true ].

	lastStackFromEnd ~= stackFromEnd
		ifTrue: [ ^ false ].

	aReferenceElement := (anAnchorInfo layoutFromEnd
		ifTrue: [ self referenceChildClosestToEndIn: aBlInfiniteRecycler state: aBlInfiniteState ]
		ifFalse: [ self referenceChildClosestToStartIn: aBlInfiniteRecycler state: aBlInfiniteState ] ).

	aReferenceElement
		ifNotNil: [ 
			self updateAnchor: anAnchorInfo fromReferenceChild: aReferenceElement.
			^ true ].

	^ false
]

{ #category : #'private - layout anchor' }
BlInfiniteLinearLayout >> updateAnchorFromPendingData: anAnchorInfo state: aBlInfiniteState [
	"If there is a pending scroll position, updates the anchor info from that data and returns true.
	false otherwise"

	<return: #Boolean>
	(aBlInfiniteState isPreLayout or: [ self hasPendingScrollPosition not ])
		ifTrue: [ ^ false ].	"validate scroll position"
	(pendingScrollPosition between: 1 and: aBlInfiniteState itemCount)
		ifFalse: [ self clearPendingScrollPosition.
			^ false ].	"if child is visible, try to make it a reference child and ensure it is fully visible.
	if child is not visible, align it depending on its virtual position."
	anAnchorInfo position: pendingScrollPosition.

	pendingScrollPositionOffset = self class invalidOffset
		ifTrue: [ self updateAnchorFromPendingDataInvalidOffset: anAnchorInfo.
			^ true ].	"override layout from end values for consistency"
	anAnchorInfo layoutFromEnd: shouldReverseLayout.	"if this changes, we should update prepareForDrop as well"
	anAnchorInfo
		coordinate: (shouldReverseLayout
				ifTrue: [ self orientation endWithPadding - pendingScrollPositionOffset ]
				ifFalse: [ self orientation startWithPadding + pendingScrollPositionOffset ]).

	^ true
]

{ #category : #'private - layout anchor' }
BlInfiniteLinearLayout >> updateAnchorFromPendingDataInvalidOffset: anAnchorInfo [
	| anElement |
	
	anElement := self childAtPosition: pendingScrollPosition.
	anElement
		"Item is not visible"
		ifNotNil: [ self updateAnchor: anAnchorInfo fromChild: anElement ]
		"Item is visible"
		ifNil: [ self hasChildren
				ifTrue: [ | aPosition |
					aPosition := self childPositionOf: (self childAt: 1).
					anAnchorInfo layoutFromEnd: pendingScrollPosition < aPosition = shouldReverseLayout ].
			anAnchorInfo assignCoordinateFromPaddingIn: self ]
]

{ #category : #'private - layout anchor' }
BlInfiniteLinearLayout >> updateAnchorInfo: anAnchorInfo recycler: aBlInfiniteRecycler state: aBlInfiniteState [

	(self updateAnchorFromPendingData: anAnchorInfo state: aBlInfiniteState)
		ifTrue: [ ^ self ].

	(self updateAnchorFromChildren: anAnchorInfo recycler: aBlInfiniteRecycler state: aBlInfiniteState)
		ifTrue: [ ^ self ].

	anAnchorInfo assignCoordinateFromPaddingIn: self.
	anAnchorInfo position: (stackFromEnd
		ifTrue: [ self state itemCount ]
		ifFalse: [ 1 ])
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutState: aLayoutDirection requiredSpace: aRequiredSpace canUseExistingSpace: canUseExistingSpace [
	"I update a layout state during a scrolling process.
	The goal is to recompute available space, scrolling offset and some other state properties"
	| aScrollingOffset |

	layoutState isInfinite: self resolveIsInfinite.
	layoutState extraSpace: self extraLayoutSpace.
	layoutState layoutDirection: aLayoutDirection.
	
	aScrollingOffset := (aLayoutDirection isStart
		ifTrue: [ self updateLayoutStateStart ]
		ifFalse: [self updateLayoutStateEnd ]).
	layoutState availableSpace: aRequiredSpace in: self.
	canUseExistingSpace
		ifTrue: [ layoutState availableSpace: layoutState availableSpace - aScrollingOffset in: self ].
	layoutState scrollingOffset: aScrollingOffset
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateEnd [
	"Return how much we can scroll without adding new children (independent of layout)"
	<return: #Number>
	| anElement |
	
	layoutState extraSpace: layoutState extraSpace + self orientation paddingEnd.
	"get the first child in the direction we are going"
	anElement := self childClosestToEnd.

	"the direction in which we are traversing children"
	layoutState itemDirection: (shouldReverseLayout
		ifTrue: [ BlInfiniteLinearLayoutItemDirection head ]
		ifFalse: [ BlInfiniteLinearLayoutItemDirection tail ]).
	
	layoutState currentPosition: (self childPositionOf: anElement) + layoutState itemDirection multiplier.
	layoutState offset: (self orientation decoratedEnd: anElement).
	
	^ (self orientation decoratedEnd: anElement) - self orientation endWithPadding
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateStart [
	"Return how much we can scroll without adding new children (independent of layout)"
	<return: #Number>
	| anElement |

	"get the first child in the direction we are going"
	anElement := self childClosestToStart.

	"the direction in which we are traversing children"
	layoutState itemDirection: (shouldReverseLayout
		ifTrue: [ BlInfiniteLinearLayoutItemDirection tail ]
		ifFalse: [ BlInfiniteLinearLayoutItemDirection head ]).
	
	layoutState currentPosition: (self childPositionOf: anElement) + layoutState itemDirection multiplier.
	layoutState offset: (self orientation decoratedStart: anElement).
		
	^ self orientation startWithPadding - (self orientation decoratedStart: anElement)
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateToFillEnd: anAnchorInfo [
	self updateLayoutStateToFillEnd: anAnchorInfo position offset: anAnchorInfo coordinate
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateToFillEnd: aPosition offset: anOffset [
	| anAvailableSpace aLimitedSpace |
	
	anAvailableSpace := self orientation endWithPadding - anOffset.
	aLimitedSpace := self orientation maximumSpace - self orientation paddingEnd.
	(aLimitedSpace isInfinite not and: [ layoutState isInfinite ])
		ifTrue: [ anAvailableSpace := aLimitedSpace ].
	
	layoutState availableSpace: anAvailableSpace in: self.

	layoutState itemDirection: (shouldReverseLayout
		ifTrue: [ BlInfiniteLinearLayoutItemDirection head ]
		ifFalse: [ BlInfiniteLinearLayoutItemDirection tail ]).

	layoutState currentPosition: aPosition.
	layoutState layoutDirection: BlInfiniteLinearLayoutDirection end.
	layoutState offset: anOffset.
	layoutState clearScrollingOffset
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateToFillStart: anAnchorInfo [
	self updateLayoutStateToFillStart: anAnchorInfo position offset: anAnchorInfo coordinate
]

{ #category : #'layout - state' }
BlInfiniteLinearLayout >> updateLayoutStateToFillStart: aPosition offset: anOffset [
	| anAvailableSpace |
	
	anAvailableSpace := anOffset - self orientation startWithPadding.
	
	layoutState availableSpace: anAvailableSpace in: self.
	layoutState itemDirection: (shouldReverseLayout
		ifTrue: [ BlInfiniteLinearLayoutItemDirection tail ]
		ifFalse: [ BlInfiniteLinearLayoutItemDirection head ]).

	layoutState currentPosition: aPosition.
	layoutState layoutDirection: BlInfiniteLinearLayoutDirection start.
	layoutState offset: anOffset.
	layoutState clearScrollingOffset
]

{ #category : #layout }
BlInfiniteLinearLayout >> validateChildrenOrder [
	"I am a class invariant"
	| aLastPosition aLastScreenLocation |
	
	self hasChildren
		ifFalse: [ ^ self ]. 

	aLastPosition := self childPositionOf: (self childAt: 1).
	aLastScreenLocation := self orientation decoratedStart: (self childAt: 1).
	
	shouldReverseLayout
		ifTrue: [ 
			2 to: self childrenCount do: [ :anIndex |
				| anElement aPosition aScreenLocation |
				anElement := self childAt: anIndex.
				aPosition := self childPositionOf: anElement.
				aScreenLocation := self orientation decoratedStart: anElement.
				aPosition < aLastPosition
					ifTrue: [ self error: 'Detected invalid position!' ].
				aScreenLocation > aLastScreenLocation
					ifTrue: [ self error: 'Detected invalid location!' ] ] ]
		ifFalse: [ 
			2 to: self childrenCount do: [ :anIndex |
				| anElement aPosition aScreenLocation |
				anElement := self childAt: anIndex.
				aPosition := self childPositionOf: anElement.
				aScreenLocation := self orientation decoratedStart: anElement.
				aPosition < aLastPosition
					ifTrue: [ self error: 'Detected invalid position!' ].
				aScreenLocation < aLastScreenLocation
					ifTrue: [ self error: 'Detected invalid location!' ] ] ]
]
