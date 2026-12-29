Trait {
	#name : #TBlHorizontalTreeFlowLayoutScrollable,
	#traits : 'TBlMiniHorizontalScrollable',
	#classTraits : 'TBlMiniHorizontalScrollable classTrait',
	#category : #'BlocPac-Scrollable-Tree-Flow'
}

{ #category : #'api - scrolling thumb' }
TBlHorizontalTreeFlowLayoutScrollable >> computeHorizontalScrollExtent [
	"Compute the horizontal extent of the horizontal scrollbar's thumb within the horizontal range.
	This value is used to compute the length of the thumb within the scrollbar's track.
	The extent is expressed in arbitrary units that must be the same as the units used by
	#computeHorizontalScrollRange and #computeHorizontalScrollOffset.
	Default implementation returns 0.
	
	Override me in your scrollable element to support scroll bars"
	<return: #Number>
	
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	^ self layout computeHorizontalScrollExtentIn: self
]

{ #category : #'api - scrolling thumb' }
TBlHorizontalTreeFlowLayoutScrollable >> computeHorizontalScrollOffset [
	"Compute the horizontal offset of the horizontal scrollbar's thumb within the horizontal range.
	The offset is expressed in arbitrary units that must be the same as the units used by
	#computeHorizontalScrollExtent and #computeHorizontalScrollRange.
	Default implementation returns 0.
	
	Override me in your scrollable element to support scroll bars"
	<return: #Number>
	
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	^ self layout computeHorizontalScrollOffsetIn: self
]

{ #category : #'api - scrolling thumb' }
TBlHorizontalTreeFlowLayoutScrollable >> computeHorizontalScrollRange [
	"Compute the horizontal range that the horizontal scrollbar represents.
	The range is expressed in arbitrary units that must be the same as the units used by
	#computeHorizontalScrollExtent and #computeHorizontalScrollOffset.
	Default implementation returns 0.
	
	Override me in your scrollable element to support scroll bars"
	<return: #Number>
	
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	^ self layout computeHorizontalScrollRangeIn: self
]

{ #category : #'api - scrolling thumb' }
TBlHorizontalTreeFlowLayoutScrollable >> onLayout: aBounds context: aBlElementBoundsUpdater [
	| aParentNode aMinChild aPreviousGeometry aCurrentGeometry |
	aParentNode := self userData at: #layoutNode ifAbsent: [ nil ].
	super onLayout: aBounds context: aBlElementBoundsUpdater.
	aParentNode ifNil: [ ^ self ].

	aMinChild := aParentNode children
			detectMin: [ :each | each element position x ].
	aMinChild
		ifNil: [ self userData removeKey: #previousHorizontalScrollGeometry ifAbsent: [  ].
			^ self ].

	aCurrentGeometry := {aMinChild element position x.
			self computeHorizontalScrollRange}.
	aPreviousGeometry := self userData
			at: #previousHorizontalScrollGeometry
			ifAbsent: [ nil ].
	self userData at: #previousHorizontalScrollGeometry put: aCurrentGeometry.
	(aPreviousGeometry isNil or: [ aCurrentGeometry = aPreviousGeometry ])
		ifTrue: [ ^ self ].

	self dispatchOnScrolled: (aPreviousGeometry first - aCurrentGeometry first) @ 0
]

{ #category : #'api - scrolling' }
TBlHorizontalTreeFlowLayoutScrollable >> scrollHorizontallyBy: aNumber [
	"Scroll horizontally by aNumber and return the distance traveled.
	The default implementation does nothing and returns 0."

	<return: #Number>
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	aNumber isZero ifTrue: [ ^ self ].
	self layout scrollHorizontallyBy: aNumber in: self.
	self dispatchOnScrolled: aNumber.
]

{ #category : #'api - scrolling' }
TBlHorizontalTreeFlowLayoutScrollable >> scrollToColumn: aColumn [
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	self layout scrollToColumn: aColumn in: self
]

{ #category : #'api - smooth changes' }
TBlHorizontalTreeFlowLayoutScrollable >> smoothNumberOfVisibleColumns: aColumnsCount [
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	self layout smoothNumberOfVisibleColumns: aColumnsCount in: self
]

{ #category : #'api - scrolling' }
TBlHorizontalTreeFlowLayoutScrollable >> smoothScrollToColumn: aColumn [
	self assert: [ self layout isKindOf: BlHorizontalTreeFlowLayout ].

	self layout smoothScrollToColumn: aColumn in: self
]
