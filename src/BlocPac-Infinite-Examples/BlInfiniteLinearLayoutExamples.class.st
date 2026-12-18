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
