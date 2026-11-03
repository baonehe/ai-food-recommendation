'use strict';
// Mermaid config for the exported page. The live preview keeps the theme's
// own mermaid.js. Every hue here is a callout colour from style.less, so the
// page uses one palette: note blue, tip green, question purple, warning amber.

const ink = '#37352F';
const font = '"Be Vietnam Pro", ui-sans-serif, -apple-system, BlinkMacSystemFont, "Segoe UI", "Helvetica Neue", Helvetica, Arial, sans-serif';

module.exports = {
	startOnLoad: false,
	theme: 'base',
	fontFamily: font,
	themeVariables: {
		background: '#FFFFFF',
		fontFamily: font,
		fontSize: '15px',
		textColor: ink,
		lineColor: '#8C9BA5',

		primaryColor: '#E7F3F8',
		primaryBorderColor: '#86B7CC',
		primaryTextColor: ink,
		secondaryColor: '#EDF3EC',
		secondaryBorderColor: '#93C2B8',
		secondaryTextColor: ink,
		tertiaryColor: '#F6F3F9',
		tertiaryBorderColor: '#BCA8DA',
		tertiaryTextColor: ink,
		mainBkg: '#E7F3F8',
		nodeBorder: '#86B7CC',
		nodeTextColor: ink,
		clusterBkg: '#F7F6F3',
		clusterBorder: '#E9E9E7',
		edgeLabelBackground: '#FFFFFF',

		actorBkg: '#E7F3F8',
		actorBorder: '#86B7CC',
		actorTextColor: ink,
		actorLineColor: '#C9D6DD',
		signalColor: '#5E7480',
		signalTextColor: ink,
		labelBoxBkgColor: '#F7F6F3',
		labelBoxBorderColor: '#D3D1CB',
		labelTextColor: ink,
		loopTextColor: ink,
		noteBkgColor: '#FBECDD',
		noteBorderColor: '#E3B78E',
		noteTextColor: ink,
		activationBkgColor: '#F6F3F9',
		activationBorderColor: '#BCA8DA',

		pie1: '#0B6E99', pie2: '#0F7B6C', pie3: '#AA520E', pie4: '#6940A5',
		pie5: '#AD1A72', pie6: '#3E7758', pie7: '#64473A', pie8: '#C6342E',
		pieStrokeColor: '#FFFFFF',
		pieStrokeWidth: '2px',
		pieOuterStrokeWidth: '0px',
		pieSectionTextColor: '#FFFFFF',
		pieTitleTextColor: ink,
		pieLegendTextColor: ink,

		cScale0: '#E7F3F8', cScale1: '#EDF3EC', cScale2: '#F6F3F9', cScale3: '#FBECDD',
		cScale4: '#FAF1F5', cScale5: '#F4EEEE', cScale6: '#E7F3F8', cScale7: '#EDF3EC',
		cScaleLabel0: ink, cScaleLabel1: ink, cScaleLabel2: ink, cScaleLabel3: ink,
		cScaleLabel4: ink, cScaleLabel5: ink, cScaleLabel6: ink, cScaleLabel7: ink,

		git0: '#0B6E99', git1: '#0F7B6C', git2: '#AA520E', git3: '#6940A5',
		git4: '#AD1A72', git5: '#3E7758', git6: '#64473A', git7: '#C6342E',

		xyChart: { plotColorPalette: '#0B6E99, #0F7B6C, #AA520E, #6940A5, #AD1A72, #3E7758' },
	},
	// Fill and stroke only. Mermaid measures text before CSS runs, so a rule
	// that changes size would overlap or clip the layout.
	themeCSS: [
		'.node polygon { fill: #FBECDD; stroke: #E3B78E; }',
		'.node circle, .node ellipse { fill: #EDF3EC; stroke: #93C2B8; }',
		'.node rect, .node polygon, .node circle, .node ellipse, .node path { stroke-width: 1.2px; }',
		'.cluster rect { stroke-dasharray: 4 3; }',
		'.flowchart-link, .edgePath .path { stroke-width: 1.4px; }',
	].join(' '),
	flowchart: { curve: 'basis', padding: 16, nodeSpacing: 44, rankSpacing: 52, wrappingWidth: 260, htmlLabels: true, useMaxWidth: true },
	sequence: { mirrorActors: false, actorMargin: 64, boxMargin: 12, noteMargin: 12, useMaxWidth: true },
	gantt: { barHeight: 22, barGap: 6, fontSize: 13, useMaxWidth: true },
};
