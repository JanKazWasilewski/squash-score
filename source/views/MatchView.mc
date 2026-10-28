import Toybox.Lang;
import Toybox.Timer;
import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Activity;
using Toybox.Application;
using Toybox.Application.Properties;
using Toybox.UserProfile;

class MatchBoundaries {
	static const TIME_HEIGHT = Graphics.getFontHeight(Graphics.FONT_SMALL) * 1.1; //height of timer and clock
	//score fonts, from the biggest to the smallest
	static const SCORE_FONTS = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD] as Array<FontType>;

	//center of the watch
	public var xCenter as Float;
	public var yCenter as Float;

	//the screen is split in two halves: the opponent at the top, the user at the bottom, matching the buttons and the tap areas
	public var yMiddle as Float;
	public var yFront as Float;
	public var yBack as Float;

	public var marginHeight as Float;

	public var yScoreOpponent as Float;
	public var yScoreUser as Float;
	public var scoreFont as FontType;

	//horizontal line separating the two halves
	public var lineStart as Float;
	public var lineEnd as Float;

	public var board as Array<Point2D>;
	public var setBallRadius as Number; //radius of the balls used to display games
	public var serverBallRadius as Number; //radius of the ball displayed next to the score of the server

	public var heart as Heart;

	function initialize(match as Match, device as DeviceSettings) {
		//calculate margins
		marginHeight = device.screenHeight * (device.screenShape == System.SCREEN_SHAPE_RECTANGLE ? 0.04 : 0.09);
		var margin_width = device.screenWidth * 0.09;

		//calculate strategic positions
		xCenter = device.screenWidth / 2f;
		yCenter = device.screenHeight / 2f;

		yBack = marginHeight;
		if(Properties.getValue("display_time")) {
			yBack += TIME_HEIGHT;
		}
		yFront = device.screenHeight - marginHeight - TIME_HEIGHT;
		yMiddle = BetterMath.mean(yFront, yBack) as Float;

		//center the scores in their halves and use the biggest font that fits
		yScoreOpponent = BetterMath.mean(yBack, yMiddle) as Float;
		yScoreUser = BetterMath.mean(yMiddle, yFront) as Float;
		scoreFont = chooseScoreFont((yMiddle - yBack) * 0.75);

		//on round watches, the separation line must fit in the circle
		var half_width = device.screenWidth / 2f;
		if(device.screenShape != System.SCREEN_SHAPE_RECTANGLE) {
			half_width = Geometry.chordLength(half_width, (yMiddle - yCenter).abs()) / 2f;
		}
		lineStart = xCenter - half_width + margin_width;
		lineEnd = xCenter + half_width - margin_width;

		//games are displayed as balls on the separation line, sized according to the screen (7 pixels on a 280 pixels wide screen)
		setBallRadius = Math.round(device.screenWidth * 0.025).toNumber();
		serverBallRadius = Math.round(device.screenWidth * 0.018).toNumber();
		var maximum_sets = match.isEndless() ? 0 : match.getMaximumSets() as Number;
		var spacing = setBallRadius * 3;
		var x_first = xCenter - spacing * (maximum_sets - 1) / 2f;
		board = new [maximum_sets] as Array<Point2D>;
		for(var i = 0; i < maximum_sets; i++) {
			board[i] = [x_first + spacing * i, yMiddle] as Point2D;
		}

		//heart rate is displayed at the end of the separation line, the icon above the line and the value below
		//size the icon according to the size of the tiny font
		var size = Math.round(Graphics.getFontHeight(Graphics.FONT_TINY) * 0.2).toNumber();
		var x_heart = (lineEnd - size * 2).toNumber();
		heart = new Heart({
			:locX => x_heart,
			:locY => (yMiddle - size * 2).toNumber(),
			:size => size
		});
		if(Properties.getValue("display_heart_rate")) {
			lineEnd = x_heart - size * 3f;
		}
	}

	static function chooseScoreFont(available_height as Float) as FontType {
		for(var i = 0; i < SCORE_FONTS.size(); i++) {
			var font = SCORE_FONTS[i];
			//number fonts have a big internal top margin, digits are about 70% of the font ascent
			if(Graphics.getFontAscent(font) * 0.7 <= available_height) {
				return font;
			}
		}
		return Graphics.FONT_LARGE;
	}
}

class MatchView extends WatchUi.View {
	const REFRESH_TIME = 1000;

	public var boundaries as MatchBoundaries?;

	private var match as Match;

	private var clock24Hour as Boolean;
	private var timeAMLabel as String;
	private var timePMLabel as String;

	private var refreshTimer as Timer.Timer;

	function initialize() {
		View.initialize();
		match = (Application.getApp() as SquashApp).getMatch() as Match;

		clock24Hour = System.getDeviceSettings().is24Hour;
		timeAMLabel = WatchUi.loadResource(Rez.Strings.time_am) as String;
		timePMLabel = WatchUi.loadResource(Rez.Strings.time_pm) as String;

		refreshTimer = new Timer.Timer();
	}

	function calculateBoundaries() as Void {
		var device = System.getDeviceSettings();
		boundaries = new MatchBoundaries(match, device);
	}

	function onShow() as Void {
		(Application.getApp() as SquashApp).getBus().register(self);
		refreshTimer.start(method(:refresh), REFRESH_TIME, true);
	}

	function onHide() as Void {
		refreshTimer.stop();
		(Application.getApp() as SquashApp).getBus().unregister(self);
	}

	function refresh() as Void {
		WatchUi.requestUpdate();
	}

	function onUpdateSettings() as Void {
		//recalculate boundaries as they change if "display time" or "display heart rate" settings are updated
		calculateBoundaries();
		WatchUi.requestUpdate();
	}

	function drawSeparation(dc as Dc) as Void {
		//boundaries cannot be null at this point
		var bd = boundaries as MatchBoundaries;

		dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
		dc.setPenWidth(2);
		dc.drawLine(bd.lineStart, bd.yMiddle, bd.lineEnd, bd.yMiddle);
		dc.setPenWidth(1);
	}

	function drawScores(dc as Dc, match as Match) as Void {
		var set = match.getCurrentSet();
		var server_team = set.getServerTeam();

		drawScore(dc, set.getScore(OPPONENT).toString(), (boundaries as MatchBoundaries).yScoreOpponent, server_team == OPPONENT);
		drawScore(dc, set.getScore(USER).toString(), (boundaries as MatchBoundaries).yScoreUser, server_team == USER);
	}

	function drawScore(dc as Dc, score as String, y as Float, server as Boolean) as Void {
		//boundaries cannot be null at this point
		var bd = boundaries as MatchBoundaries;

		var color = server ? Graphics.COLOR_BLUE : Graphics.COLOR_WHITE;
		UIHelpers.drawHighlightedNumber(dc, bd.xCenter, y, bd.scoreFont, score, color, 2, 4);

		//draw a ball next to the score of the server
		if(server) {
			var x = bd.xCenter - dc.getTextWidthInPixels(score, bd.scoreFont) / 2f - bd.serverBallRadius * 3;
			dc.setColor(Graphics.COLOR_YELLOW, Graphics.COLOR_TRANSPARENT);
			dc.fillCircle(x, y, bd.serverBallRadius);
		}
	}

	function drawSets(dc as Dc, match as Match) as Void {
		//boundaries cannot be null at this point
		var bd = boundaries as MatchBoundaries;

		//no ball is computed in endless mode
		var sets = match.getSets();
		for(var i = 0; i < bd.board.size(); i++) {
			var color;
			if(i < sets.size()) {
				var set = sets.get(i) as MatchSet;
				if(set.hasEnded()) {
					var winner = set.getWinner();
					color = winner == USER ? Graphics.COLOR_GREEN : Graphics.COLOR_RED;
				}
				else {
					color = Graphics.COLOR_BLUE;
				}
			}
			else {
				color = Graphics.COLOR_WHITE;
			}
			dc.setColor(color, Graphics.COLOR_TRANSPARENT);
			dc.fillCircle(bd.board[i][0] as Float, bd.board[i][1] as Float, bd.setBallRadius);
		}
	}

	function drawTimer(dc as Dc, match as Match) as Void {
		//boundaries cannot be null at this point
		var bd = boundaries as MatchBoundaries;

		dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
		dc.drawText(
			bd.xCenter,
			bd.yFront + MatchBoundaries.TIME_HEIGHT * 0.1 as Float,
			Graphics.FONT_SMALL,
			Helpers.formatDuration(match.getDuration()),
			Graphics.TEXT_JUSTIFY_CENTER
		);
	}

	function drawTime(dc as Dc) as Void {
		//boundaries cannot be null at this point
		var bd = boundaries as MatchBoundaries;

		var time_label = Helpers.formatCurrentTime(clock24Hour, timeAMLabel, timePMLabel);
		dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
		dc.drawText(
			bd.xCenter,
			bd.marginHeight - MatchBoundaries.TIME_HEIGHT * 0.1 as Float,
			Graphics.FONT_SMALL,
			time_label,
			Graphics.TEXT_JUSTIFY_CENTER
		);
	}

	function onUpdate(dc as Dc) {
		//when onUpdate is called, the entire view is cleared on some watches (reported by users with vivoactive 4 and venu)
		//do not try to update only a part of the view, clean the entire screen
		dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
		dc.clear();
		if(dc has :setAntiAlias) {
			dc.setAntiAlias(true);
		}

		if(boundaries == null) {
			calculateBoundaries();
		}

		//draw the scores first because their highlighting rectangles would hide the games
		drawScores(dc, match);
		drawSeparation(dc);
		drawSets(dc, match);
		drawTimer(dc, match);

		if(Properties.getValue("display_time")) {
			drawTime(dc);
		}

		if(Properties.getValue("display_heart_rate")) {
			//boundaries cannot be null at this point
			var bd = boundaries as MatchBoundaries;
			bd.heart.draw(dc);
		}
	}
}

class MatchViewDelegate extends WatchUi.BehaviorDelegate {

	private var view as MatchView;

	function initialize(v as MatchView) {
		view = v;
		BehaviorDelegate.initialize();
	}

	function onMenu() {
		var menu = new WatchUi.Menu2({:title => Rez.Strings.menu_title});
		menu.addItem(new WatchUi.MenuItem(Rez.Strings.menu_resume_match, null, :menu_resume_match, null));
		menu.addItem(new WatchUi.MenuItem(Rez.Strings.menu_end_match, null, :menu_end_match, null));
		menu.addItem(new WatchUi.MenuItem(Rez.Strings.menu_reset_match, null, :menu_reset_match, null));
		menu.addItem(new WatchUi.MenuItem(Rez.Strings.menu_exit, null, :menu_exit, null));

		WatchUi.pushView(menu, new MatchMenuDelegate(), WatchUi.SLIDE_IMMEDIATE);
		return true;
	}

	function onKey(event as WatchUi.KeyEvent) {
		if(event.getKey() == KEY_ENTER) {
			return onMenu();
		}
		return false;
	}

	function manageScore(team as Team) as Boolean {
		var match = (Application.getApp() as SquashApp).getMatch() as Match;
		match.score(team);
		var winner = match.getCurrentSet().getWinner();
		if(winner != null) {
			WatchUi.switchToView(new SetResultView(), new SetResultViewDelegate(), WatchUi.SLIDE_IMMEDIATE);
		}
		else {
			WatchUi.requestUpdate();
		}
		return true;
	}

	function onNextPage() {
		//user team scores
		return manageScore(USER);
	}

	function onPreviousPage() {
		//opponent team scores
		return manageScore(OPPONENT);
	}

	//undo last action
	function onBack() {
		var match = (Application.getApp() as SquashApp).getMatch() as Match;
		if(match.getTotalRalliesNumber() > 0) {
			//undo last rally
			match.undo();
			WatchUi.requestUpdate();
		}
		else if(match.getSets().size() == 1) {
			if(match.hasWarmup()) {
				//do not try to get back to the warmup phase
				//ending the warmup added a lap in the activity, so it is not possible to go back
				//ask for confirmation before discarding the match
				//user may not want to loose the warmup phase
				var discard_match_confirmation = new WatchUi.Confirmation(WatchUi.loadResource(Rez.Strings.discard_match) as String);
				WatchUi.pushView(discard_match_confirmation, new DiscardMatchConfirmationDelegate(), WatchUi.SLIDE_IMMEDIATE);
			}
			else {
				//the match can be discarded without configuration because it has not been started yet
				match.discard();
				//return to the initial view
				WatchUi.switchToView(new InitialView(), new InitialViewDelegate(), WatchUi.SLIDE_IMMEDIATE);
			}
		}
		return true;
	}

	function onTap(event) {
		if(view.boundaries != null) {
			//boundaries cannot be null at this point
			var bd = view.boundaries as MatchBoundaries;
			if(event.getCoordinates()[1] < bd.yMiddle) {
				//opponent team scores
				manageScore(OPPONENT);
			}
			else {
				//user team scores
				manageScore(USER);
			}
		}
		return true;
	}
}
