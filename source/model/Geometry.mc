import Toybox.Lang;
import Toybox.Graphics;
using Toybox.Math;

module Geometry {

	function chordLength(radius as Float, inner_radius as Float) as Float {
		return 2f * Math.sqrt(Math.pow(radius, 2) - Math.pow(inner_radius, 2)) as Float;
	}
}
