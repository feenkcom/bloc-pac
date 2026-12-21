Class {
	#name : #BlInfiniteLinearLayoutExamples,
	#superclass : #Object,
	#category : #'BlocPac-Infinite-Examples'
}

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> disablingEndGapClosesGap [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list |
	list := self endGapRemainsAfterLastItemShrinks.
	list layout allowEndGap: false.
	list forceLayout.
	self assert: list layout allowsEndGap not.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> endGapClosesByDefault [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list originalTop |
	list := self listScrolledToEnd.
	self assert: list layout allowsEndGap not.
	originalTop := (self lastItemIn: list) bounds inParent top.
	self shrinkLastItemIn: list.
	self assert: (self lastItemIn: list) bounds inParent top > originalTop.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> endGapRemainsAfterLastItemShrinks [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list originalBounds shortenedBounds |
	list := self listScrolledToEnd.
	list layout allowEndGap: true.
	self assert: list layout allowsEndGap.
	originalBounds := (self lastItemIn: list) bounds inParent asRectangle.
	self shrinkLastItemIn: list.
	shortenedBounds := (self lastItemIn: list) bounds inParent asRectangle.
	self assert: shortenedBounds top equals: originalBounds top.
	self assert: shortenedBounds height < originalBounds height.
	self
		assert: list height - shortenedBounds bottom
		equals: originalBounds height - shortenedBounds height.
	list requestLayout.
	list forceLayout.
	self
		assert: (self lastItemIn: list) bounds inParent asRectangle
		equals: shortenedBounds.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> explicitScrollToLastItemClosesEndGap [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list |
	list := self endGapRemainsAfterLastItemShrinks.
	list layout scrollToPosition: list layout itemCount.
	list forceLayout.
	self assert: list layout allowsEndGap.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #private }
BlInfiniteLinearLayoutExamples >> lastItemIn: aList [
	^ aList layout childAtPosition: aList layout itemCount
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> lastItemStaysVisibleAfterLargeShrink [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list tallHeight |
	list := self listScrolledToEnd.
	list layout allowEndGap: true.
	tallHeight := list height * 2.
	(self lastItemIn: list)
		constraintsDo: [ :constraints | constraints vertical exact: tallHeight ].
	list forceLayout.
	list scrollBy: 0 @ tallHeight.
	list forceLayout.
	self assert: (self lastItemIn: list) bounds inParent top < -20.
	self shrinkLastItemIn: list.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> listScrolledToEnd [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list |
	list := BlInfiniteLinearLayoutExampleElement new
			size: 200 @ 150;
			outskirts: BlOutskirts outside;
			border: (BlBorder paint: Color blue width: 2);
			items: 5;
			itemConstraintsDo: [ :constraints | 
				constraints horizontal matchParent.
				constraints vertical exact: 50 ];
			yourself.
	list forceLayout.
	list layout scrollToPosition: list layout itemCount.
	list forceLayout.
	self assert: list canScrollUp.
	self assert: list canScrollDown not.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> scrollbarExtentEstimateAfterWheelScrolling [
	<gtExample>
	<return: #Number>
	| list estimate |
	list := self wheelScrollingKeepsThumbSizeForUnevenItems element children first.
	estimate := list layout scrollbarExtentEstimate.
	self assert: estimate equals: 18.0.
	self
		assert: estimate * list dataSource itemCount
		equals: list computeVerticalScrollRange.
	^ estimate
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> scrollbarExtentEstimateRefreshesAfterViewportResize [
	<gtExample>
	<return: #BlScripter>
	| scripter list initialEstimate resizedEstimate |
	scripter := self wheelScrollingKeepsThumbSizeForUnevenItems.
	list := scripter element children first.
	initialEstimate := list layout scrollbarExtentEstimate.
	self assert: initialEstimate equals: 18.0.

	scripter
		doStep: [ :step | 
			step
				label: 'Measure a different width without resizing';
				onBreadthFirstChildOfClass: BlInfiniteLinearLayoutExampleElement;
				block: [ :target | 
					target measure: (BlExtentMeasurementSpec atMost: 210 @ 240).
					self assert: target layout width equals: 210.
					self assert: target width equals: 200.
					target computeVerticalScrollRange.
					self assert: target layout scrollbarExtentEstimate equals: initialEstimate.
					target requestLayout ] ].
	scripter pulseUntilReady.
	self assert: list layout scrollbarExtentEstimate equals: initialEstimate.

	scripter
		doStep: [ :step | 
			step
				label: 'Resize the list to a narrower width';
				onBreadthFirstChildOfClass: BlInfiniteLinearLayoutExampleElement;
				block: [ :target | target width: 180 ] ].
	scripter pulseUntilReady.
	self assert: list extent equals: 180 @ 240.
	resizedEstimate := list layout scrollbarExtentEstimate.
	self assert: resizedEstimate equals: 72.0.
	^ scripter
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> scrollbarSeekRequestedBeforeLayout [
	<gtExample>
	<return: #BlScrollbarSeekRequestedEvent>
	| list scrollbar container space scrollDistance travel clickPosition seekEvent |
	list := BlInfiniteLinearLayoutExampleElement new
			size: 200 @ 150;
			items: 20;
			itemConstraintsDo: [ :constraints | 
				constraints horizontal matchParent.
				constraints vertical exact: 50 ].
	scrollbar := BlVerticalScrollbarElement new.
	scrollbar attachTo: list.
	container := BlElement new
			size: 220 @ 150;
			layout: BlLinearLayout horizontal;
			addChild: list;
			addChild: scrollbar.
	space := BlScripterSpace new extent: 220 @ 150.
	space addChild: container.
	space pulse.

	list
		when: BlScrollbarSeekRequestedEvent
		doOnce: [ :event | 
			self assert: event source == scrollbar.
			self assert: event target == list.
			self assert: list layout hasPendingScrollPosition.
			self assert: list computeVerticalScrollOffset equals: 0.0.
			seekEvent := event ].
	scrollDistance := list computeVerticalScrollRange
			- list computeVerticalScrollExtent.
	travel := scrollbar height - scrollbar thumb height.
	clickPosition := scrollbar track boundsInSpace center x
			@ (scrollbar boundsInSpace top + (travel / 2)).
	BlSpace
		simulateEvents: {BlMouseDownEvent primary position: clickPosition.
				BlMouseUpEvent primary position: clickPosition}
		on: scrollbar.
	self assert: seekEvent notNil.
	self
		assert: (list computeVerticalScrollOffset closeTo: scrollDistance / 2 epsilon: 0.01).
	^ seekEvent
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> scrollingUpReducesEndGap [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list originalBottom |
	list := self endGapRemainsAfterLastItemShrinks.
	originalBottom := (self lastItemIn: list) bounds inParent bottom.
	self assert: list canScrollDown not.
	list scrollBy: 0 @ 10.
	list forceLayout.
	self
		assert: (self lastItemIn: list) bounds inParent bottom
		equals: originalBottom.
	self assert: list canScrollUp.
	list scrollBy: 0 @ -10.
	list forceLayout.
	self
		assert: (self lastItemIn: list) bounds inParent bottom
		equals: originalBottom + 10.
	^ list
]

{ #category : #private }
BlInfiniteLinearLayoutExamples >> shrinkLastItemIn: aList [
	(self lastItemIn: aList)
		constraintsDo: [ :constraints | constraints vertical exact: 20 ].
	aList forceLayout
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> viewportResizeClosesEndGap [
	<gtExample>
	<return: #BlInfiniteLinearLayoutExampleElement>
	| list newHeight |
	list := self endGapRemainsAfterLastItemShrinks.
	newHeight := list height + 20.
	list size: list width @ newHeight.
	list forceLayout.
	self assert: list height equals: newHeight.
	self assert: (self lastItemIn: list) bounds inParent bottom equals: list height.
	^ list
]

{ #category : #examples }
BlInfiniteLinearLayoutExamples >> wheelScrollingKeepsThumbSizeForUnevenItems [
	<gtExample>
	<return: #BlScripter>
	| shortColors list scrollbar container scripter initialHeight |
	shortColors := (Color wheel: 40) first: 20.
	list := BlInfiniteLinearLayoutExampleElement new
			size: 200 @ 240;
			items: 40;
			itemConstraintsDo: [ :constraints | constraints horizontal matchParent ];
			itemDo: [ :each | 
				each
					height: ((shortColors includes: each background paint color)
							ifTrue: [ 18 ]
							ifFalse: [ 72 ]) ].
	scrollbar := BlVerticalScrollbarElement new.
	scrollbar attachTo: list.
	container := BlElement new
			size: 220 @ 240;
			layout: BlLinearLayout horizontal;
			addChild: list;
			addChild: scrollbar.
	scripter := BlScripter new.
	scripter extent: 220 @ 240.
	scripter element: container.
	initialHeight := scrollbar thumb height.
	scripter mouseWheel
		downBy: 60;
		onBreadthFirstChildOfClass: BlInfiniteLinearLayoutExampleElement;
		play.
	scripter wait
		forEmptySpaceTaskQueueTimeout: 2 seconds;
		play.
	self assert: list dataSource itemCount equals: 40.
	self assert: list canScrollUp.
	self assert: (list children anySatisfy: [ :each | each height = 72 ]).
	self assert: scrollbar thumb height equals: initialHeight.
	^ scripter
]
