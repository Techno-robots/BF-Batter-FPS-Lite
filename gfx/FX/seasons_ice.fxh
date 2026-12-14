Includes = {
	"seasons.fxh"
}

PixelShader =
{
	# Half float: the DDS loader takes no uncompressed unorm format, and block compression would wreck a field the edge normal differentiates.
	TextureSampler IceCoastDistanceTexture
	{
		Ref = IceCoastDistance
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Clamp"
	}

	# Runtime-baked by CGraphicalMap: 0 on a lane's centre line, 1 at the bake's max distance.
	TextureSampler IceLaneDistanceTexture
	{
		Ref = IceLaneDistance
		MagFilter = "Linear"
		MinFilter = "Linear"
		MipFilter = "Linear"
		SampleModeU = "Wrap"
		SampleModeV = "Clamp"
	}

	Code
	[[
		// Must move with MaxDistanceWorld in CGraphicalMap::RebuildIceLaneTexture.
		static const float SEASONS_ICE_LANE_MAX_DISTANCE = 100.0;
		static const float SEASONS_MAP_HEIGHT = 3616.0;	// World Z extent, for reading latitude as distance

		// Both bakes emit this size, and the bicubic fetch below weights its taps against it.
		static const float2 SEASONS_ICE_DISTANCE_FIELD_SIZE = float2( 2048.0, 904.0 );

		// Width, in coverage, over which two ice sources round into each other instead of creasing.
		static const float SEASONS_ICE_SOURCE_BLEND = 0.08;

		// Signed distance to the nearest voronoi border, so cell interiors freeze ahead of channels; octaves fade out as their cells fall toward the pixel footprint, where razor walls can only alias.
		float SeasonCalcPlateNoise( float2 MapCoords, float NoiseScale, float Octaves, float FootprintUV )
		{
			float EdgeNoise = 0.0;
			float NoiseTiles = SeasonNoiseTiles( NoiseScale );
			const float2 NoiseBaseUV = SeasonNoiseBaseUV( MapCoords );
			float ResolvedAmplitudeSum = 0.0;
			float OctaveAmplitude = 1.0;
			const int OctaveCount = int( clamp( Octaves, 1.0, 4.0 ) + 0.5 );
			const float NominalAmplitudeSum = 2.0 - exp2( 1.0 - float( OctaveCount ) );
			for ( int Octave = 0; Octave < OctaveCount; ++Octave )
			{
				float OctaveResolve = SeasonOctaveResolve( NoiseTiles, FootprintUV );
				if ( OctaveResolve <= 0.0 )
				{
					break;
				}
				float BorderDistance = SeasonCellularBorderDistance( NoiseBaseUV * NoiseTiles, NoiseTiles, _SeasonIcePlateRounding );
				// The smooth clip keeps this C1: a hard clamp corners here, and the rim normals cut.
				EdgeNoise += ( smoothstep( 0.0, 1.0, BorderDistance * _SeasonIceNoiseContrast ) * 2.0 - 1.0 ) * OctaveAmplitude * OctaveResolve;
				ResolvedAmplitudeSum += OctaveAmplitude * OctaveResolve;
				OctaveAmplitude *= 0.5;
				NoiseTiles *= 2.0;
			}
			// Normalized by the octaves that survived, so the plates flatten toward the smooth field with distance instead of coarsening.
			return EdgeNoise / max( ResolvedAmplitudeSum, NominalAmplitudeSum * 0.2 );
		}

		// Cubic B-spline over sixteen integer texel fetches; no hardware filtering on purpose, the filter unit quantizes its blend weights and a razor edge renders that as texel-sized steps.
		float SeasonSampleFieldBicubic( PdxTextureSampler2D Texture, float2 UV, float2 TextureSize )
		{
			float2 Coord = UV * TextureSize - 0.5;
			float2 Index = floor( Coord );
			float2 F = Coord - Index;
			float2 F2 = F * F;
			float2 F3 = F2 * F;

			float2 W0 = ( -F3 + 3.0 * F2 - 3.0 * F + 1.0 ) / 6.0;
			float2 W1 = ( 3.0 * F3 - 6.0 * F2 + 4.0 ) / 6.0;
			float2 W2 = ( -3.0 * F3 + 3.0 * F2 + 3.0 * F + 1.0 ) / 6.0;
			float2 W3 = F3 / 6.0;

			int Width = int( TextureSize.x );
			int Height = int( TextureSize.y );
			int BaseX = int( Index.x + TextureSize.x );
			int BaseY = int( Index.y );

			float WeightsX[4] = { W0.x, W1.x, W2.x, W3.x };
			float WeightsY[4] = { W0.y, W1.y, W2.y, W3.y };
			float Sum = 0.0;
			for ( int TapY = 0; TapY < 4; ++TapY )
			{
				int TexelY = clamp( BaseY - 1 + TapY, 0, Height - 1 );
				float Row = 0.0;
				for ( int TapX = 0; TapX < 4; ++TapX )
				{
					int TexelX = ( BaseX - 1 + TapX ) % Width;
					Row += PdxTex2DLoad( Texture, int2( TexelX, TexelY ), 0 ).r * WeightsX[ TapX ];
				}
				Sum += Row * WeightsY[ TapY ];
			}
			return Sum;
		}

		// Both distance fields share the bake footprint, so one weight and address pass feeds two loads per tap.
		float2 SeasonSampleFieldPairBicubic( PdxTextureSampler2D TextureA, PdxTextureSampler2D TextureB, float2 UV, float2 TextureSize )
		{
			float2 Coord = UV * TextureSize - 0.5;
			float2 Index = floor( Coord );
			float2 F = Coord - Index;
			float2 F2 = F * F;
			float2 F3 = F2 * F;

			float2 W0 = ( -F3 + 3.0 * F2 - 3.0 * F + 1.0 ) / 6.0;
			float2 W1 = ( 3.0 * F3 - 6.0 * F2 + 4.0 ) / 6.0;
			float2 W2 = ( -3.0 * F3 + 3.0 * F2 + 3.0 * F + 1.0 ) / 6.0;
			float2 W3 = F3 / 6.0;

			int Width = int( TextureSize.x );
			int Height = int( TextureSize.y );
			int BaseX = int( Index.x + TextureSize.x );
			int BaseY = int( Index.y );

			float WeightsX[4] = { W0.x, W1.x, W2.x, W3.x };
			float WeightsY[4] = { W0.y, W1.y, W2.y, W3.y };
			float2 Sum = float2( 0.0, 0.0 );
			for ( int TapY = 0; TapY < 4; ++TapY )
			{
				int TexelY = clamp( BaseY - 1 + TapY, 0, Height - 1 );
				float2 Row = float2( 0.0, 0.0 );
				for ( int TapX = 0; TapX < 4; ++TapX )
				{
					int2 Texel = int2( ( BaseX - 1 + TapX ) % Width, TexelY );
					Row += float2( PdxTex2DLoad( TextureA, Texel, 0 ).r, PdxTex2DLoad( TextureB, Texel, 0 ).r ) * WeightsX[ TapX ];
				}
				Sum += Row * WeightsY[ TapY ];
			}
			return Sum;
		}

		// A plain max creases where the winner switches, and a crease in the coverage steps its gradient, which the lip normal draws as a hard line along every coast.
		float SeasonSmoothMax( float A, float B, float K )
		{
			float SafeK = max( K, 0.0001 );
			float H = saturate( 0.5 + 0.5 * ( A - B ) / SafeK );
			return lerp( B, A, H ) + SafeK * H * ( 1.0 - H );
		}

		// The baked inputs at one map position: the coastal falloff already shaped by its band, the lane distance in world units, and the three noise fields.
		struct SSeasonIceSources
		{
			float _CoastFalloff;
			float _LaneDistance;
			float _LineNoise;
			float _LaneWobble;
			float _SnowPatchMask;
		};

		float SeasonCalcCoastFalloff( float CoastDistance )
		{
			float CoastGradient = 1.0 - saturate( CoastDistance / _SeasonIceCoastReach );
			float CoastBand = max( _SeasonIceCoastSoftness, 0.00001 );
			return RemapClamped( CoastGradient, 0.5 - CoastBand, 0.5 + CoastBand, 0.0, 1.0 );
		}

		// The main path reads the distance fields bilinearly; the lip probes ask for the bicubic read so their finite differences see no filter steps.
		SSeasonIceSources SeasonFetchIceSourcesEx( float2 MapCoords, bool Bicubic, bool CoastOn, bool LanesOn )
		{
			SSeasonIceSources Sources;
			Sources._CoastFalloff = 0.0;
			Sources._LaneDistance = SEASONS_ICE_LANE_MAX_DISTANCE;

			float2 FieldUV = float2( MapCoords.x, 1.0 - MapCoords.y );

			float4 Noise = SeasonIceNoiseAt( MapCoords );
			Sources._LineNoise = Noise.r * 2.0 - 1.0;
			Sources._LaneWobble = Noise.g * 2.0 - 1.0;
			Sources._SnowPatchMask = Noise.b;

			float CoastDistance = 0.0;
			if ( !Bicubic )
			{
				if ( CoastOn )
				{
					CoastDistance = PdxTex2D( IceCoastDistanceTexture, FieldUV ).r;
				}
				if ( LanesOn )
				{
					Sources._LaneDistance = PdxTex2D( IceLaneDistanceTexture, FieldUV ).r * SEASONS_ICE_LANE_MAX_DISTANCE;
				}
			}
			else if ( CoastOn && LanesOn )
			{
				float2 Distances = SeasonSampleFieldPairBicubic( IceCoastDistanceTexture, IceLaneDistanceTexture, FieldUV, SEASONS_ICE_DISTANCE_FIELD_SIZE );
				CoastDistance = Distances.x;
				Sources._LaneDistance = Distances.y * SEASONS_ICE_LANE_MAX_DISTANCE;
			}
			else if ( CoastOn )
			{
				CoastDistance = SeasonSampleFieldBicubic( IceCoastDistanceTexture, FieldUV, SEASONS_ICE_DISTANCE_FIELD_SIZE );
			}
			else if ( LanesOn )
			{
				Sources._LaneDistance = SeasonSampleFieldBicubic( IceLaneDistanceTexture, FieldUV, SEASONS_ICE_DISTANCE_FIELD_SIZE ) * SEASONS_ICE_LANE_MAX_DISTANCE;
			}

			if ( CoastOn )
			{
				Sources._CoastFalloff = SeasonCalcCoastFalloff( CoastDistance );
			}

			return Sources;
		}

		SSeasonIceSources SeasonFetchIceSources( float2 MapCoords, bool Bicubic )
		{
			bool CoastOn = _SeasonIceCoastStrength > 0.0 && _SeasonIceCoastReach > 0.0;
			bool LanesOn = _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0;
			return SeasonFetchIceSourcesEx( MapCoords, Bicubic, CoastOn, LanesOn );
		}

		float SeasonApplyIceLaneCarve( float BaseCoverage, float LaneDistance, float LaneWobble )
		{
			float LaneWallStart = _SeasonIceLaneReach * ( 1.0 - saturate( _SeasonIceLaneEdgeSoftness ) );

			// Wobbling the distance bends the banks without moving the route.
			if ( _SeasonIceLaneNoiseAmplitude > 0.0 )
			{
				LaneDistance += LaneWobble * _SeasonIceLaneNoiseAmplitude * saturate( LaneDistance / max( _SeasonIceLaneReach, 0.0001 ) );
			}
			float LaneCeiling = smoothstep( LaneWallStart, _SeasonIceLaneReach, LaneDistance );
			float LaneCap = lerp( 1.0, LaneCeiling, _SeasonIceLaneCarveDepth );
			return SeasonSmoothMin( BaseCoverage, LaneCap, SEASONS_ICE_SOURCE_BLEND, 1.0 / SEASONS_ICE_SOURCE_BLEND );
		}

		// The smooth base coverage before the plate noise: latitude cold, coastal source, lane carve. The cold fields and the sources come in prebuilt so the main path shares them with its early-out bounds.
		float SeasonCalcIceBaseCoverage( float2 MapCoords, SSeasonColdField Field, SSeasonColdField SnowField, SSeasonIceSources Sources, out float OutColdCoverage )
		{
			float EdgeWidth = max( _SeasonIceEdgeWidth, 0.0001 );
			float CoastEdgeWidth = max( _SeasonIceCoastEdgeWidth, 0.0001 );
			bool LanesOn = _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0;

			// Wobbles in latitude, unlike the terrain snow line's coverage-space wobble: the displacement survives the plate noise on top.
			float LineNoise = Sources._LineNoise;
			Field._Noise = LineNoise;
			Field._Latitude = MapCoords.y + LineNoise * _SeasonIceLineNoiseAmplitude;
			float Cold = SeasonCalcColdCoverage( Field, _SeasonIceMargin, EdgeWidth );
			OutColdCoverage = Cold;

			float CoastalIce = 0.0;
			if ( Sources._CoastFalloff > 0.0 )
			{
				// Gated by the land snow line, not the ocean ice line: shores freeze where the coast is wintry, so the coastal sheet always matches the snow on the land it hugs.
				float CoastCold = SeasonCalcColdCoverage( SnowField, _SeasonIceCoastLead, CoastEdgeWidth );
				CoastalIce = Sources._CoastFalloff * CoastCold * _SeasonIceCoastStrength;
			}

			// The smooth max lifts the value by at most a quarter of the blend width, so the warm-water early-out bound holds.
			float BaseCoverage = SeasonSmoothMax( Cold, CoastalIce, SEASONS_ICE_SOURCE_BLEND );

			// Shipping channels stay open. A ceiling rather than a subtraction: at full depth the channel is open water however thick the sheet is.
			if ( LanesOn )
			{
				BaseCoverage = SeasonApplyIceLaneCarve( BaseCoverage, Sources._LaneDistance, Sources._LaneWobble );
			}

			return BaseCoverage;
		}

		SSeasonColdField SeasonEmptyColdField()
		{
			SSeasonColdField Field;
			Field._Latitude = 0.0;
			Field._LineNorth = 0.0;
			Field._LineSouth = 0.0;
			Field._FadeNorth = 0.0;
			Field._FadeSouth = 0.0;
			Field._Noise = 0.0;
			return Field;
		}

		// Smooth coverage at a lip probe. The centre pixel's curve fields stand in, a probe step is far below anything the curves resolve, and the
		// distance fields are read bicubically so the finite differences see no filter steps.
		float SeasonCalcIceProbeBaseCoverageEx( float2 ProbeCoords, SSeasonColdField Field, SSeasonColdField SnowField, bool ProbeCoast, bool ProbeLanes )
		{
			SnowField._Latitude = ProbeCoords.y;
			SSeasonIceSources Sources = SeasonFetchIceSourcesEx( ProbeCoords, true, ProbeCoast, ProbeLanes );
			float ColdCoverage;
			if ( ProbeLanes || !( _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0 ) )
			{
				return SeasonCalcIceBaseCoverage( ProbeCoords, Field, SnowField, Sources, ColdCoverage );
			}

			// Lanes are enabled globally but guaranteed saturated (LaneCap = 1.0) across the full bicubic stencil: skip all 16 IceLaneDistance loads while preserving exact SmoothMin with 1.0.
			float EdgeWidth = max( _SeasonIceEdgeWidth, 0.0001 );
			float CoastEdgeWidth = max( _SeasonIceCoastEdgeWidth, 0.0001 );
			Field._Noise = Sources._LineNoise;
			Field._Latitude = ProbeCoords.y + Sources._LineNoise * _SeasonIceLineNoiseAmplitude;
			float Cold = SeasonCalcColdCoverage( Field, _SeasonIceMargin, EdgeWidth );

			float CoastalIce = 0.0;
			if ( Sources._CoastFalloff > 0.0 )
			{
				float CoastCold = SeasonCalcColdCoverage( SnowField, _SeasonIceCoastLead, CoastEdgeWidth );
				CoastalIce = Sources._CoastFalloff * CoastCold * _SeasonIceCoastStrength;
			}

			float BaseCoverage = SeasonSmoothMax( Cold, CoastalIce, SEASONS_ICE_SOURCE_BLEND );
			return SeasonSmoothMin( BaseCoverage, 1.0, SEASONS_ICE_SOURCE_BLEND, 1.0 / SEASONS_ICE_SOURCE_BLEND );
		}

		float SeasonCalcIceProbeBaseCoverage( float2 ProbeCoords, SSeasonColdField Field, SSeasonColdField SnowField )
		{
			bool CoastOn = _SeasonIceCoastStrength > 0.0 && _SeasonIceCoastReach > 0.0;
			bool LanesOn = _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0;
			return SeasonCalcIceProbeBaseCoverageEx( ProbeCoords, Field, SnowField, CoastOn, LanesOn );
		}

		// The rim's outward direction from finite differences of the full coverage. The step is knob-derived, never the camera's, so it resolves the
		// finest plate wall; the centre is re-read the probes' way so all three samples share one filter.
		float2 SeasonCalcIceLipOutward( float3 WorldSpacePos, SSeasonColdField Field, SSeasonColdField SnowField, float FootprintUV, float CentrePlateNoise )
		{
			float ProbeStep = 0.5;
			if ( _SeasonIceDepthNoise > 0.0 )
			{
				// The finest feature is a wall transition, one contrast-th of the finest cell; half of that puts two probe samples inside every wall.
				float FinestPlateCell = ( SEASONS_MAP_HEIGHT / SEASONS_MAP_ASPECT ) / ( SeasonNoiseTiles( _SeasonIceNoiseScale ) * exp2( clamp( _SeasonIceNoiseOctaves, 1.0, 4.0 ) - 1.0 ) );
				float FinestPlateWall = FinestPlateCell / max( _SeasonIceNoiseContrast, 1.0 );
				ProbeStep = clamp( FinestPlateWall * 0.5, 0.02, 0.5 );
			}

			float2 Centre = WorldSpacePos.xz * _WorldSpaceToTerrain0To1;
			float2 ProbeEast = ( WorldSpacePos.xz + float2( ProbeStep, 0.0 ) ) * _WorldSpaceToTerrain0To1;
			float2 ProbeNorth = ( WorldSpacePos.xz + float2( 0.0, ProbeStep ) ) * _WorldSpaceToTerrain0To1;

			// Skip 48 bicubic coast loads when the snow line cannot reach any of the three probes, and skip 48 bicubic lane loads when far outside lane carve reach.
			bool ProbeCoast = _SeasonIceCoastStrength > 0.0 && _SeasonIceCoastReach > 0.0 && SeasonCalcColdCoverage( SnowField, _SeasonIceCoastLead + 0.0005, max( _SeasonIceCoastEdgeWidth, 0.0001 ) ) > 0.0;
			bool ProbeLanes = _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0;
			if ( ProbeLanes )
			{
				float CenterLaneDist = PdxTex2D( IceLaneDistanceTexture, float2( Centre.x, 1.0 - Centre.y ) ).r * SEASONS_ICE_LANE_MAX_DISTANCE;
				if ( CenterLaneDist > _SeasonIceLaneReach + max( _SeasonIceLaneNoiseAmplitude, 0.0 ) + 16.0 )
				{
					ProbeLanes = false;
				}
			}

			float CoverageCentre = SeasonCalcIceProbeBaseCoverageEx( Centre, Field, SnowField, ProbeCoast, ProbeLanes ) + CentrePlateNoise * _SeasonIceDepthNoise;
			float CoverageEast = SeasonCalcIceProbeBaseCoverageEx( ProbeEast, Field, SnowField, ProbeCoast, ProbeLanes );
			float CoverageNorth = SeasonCalcIceProbeBaseCoverageEx( ProbeNorth, Field, SnowField, ProbeCoast, ProbeLanes );
			if ( _SeasonIceDepthNoise > 0.0 && SeasonOctaveResolve( SeasonNoiseTiles( _SeasonIceNoiseScale ), FootprintUV ) > 0.0 )
			{
				CoverageEast += SeasonCalcPlateNoise( ProbeEast, _SeasonIceNoiseScale, _SeasonIceNoiseOctaves, FootprintUV ) * _SeasonIceDepthNoise;
				CoverageNorth += SeasonCalcPlateNoise( ProbeNorth, _SeasonIceNoiseScale, _SeasonIceNoiseOctaves, FootprintUV ) * _SeasonIceDepthNoise;
			}

			float2 CoverageGradient = float2( CoverageEast - CoverageCentre, CoverageNorth - CoverageCentre );
			return -CoverageGradient / max( length( CoverageGradient ), 0.0001 );
		}

		// Water freezes where the cold field crosses 0.5; every noise layer adds in coverage units. The curve fields go back to the caller for the lip probes.
		void SeasonCalcIceCoverage( float2 MapCoords, out float IceCoverage, out float IceSnowCoverage, out float DebugFieldValue, out float DebugPlateNoise, out SSeasonColdField OutField, out SSeasonColdField OutSnowField )
		{
			IceCoverage = 0.0;
			IceSnowCoverage = 0.0;
			DebugFieldValue = 0.0;
			// A saturated value reads as no wall nearby in the lip's wall blend, true on every skip.
			DebugPlateNoise = 1.0;
			OutField = SeasonEmptyColdField();
			OutSnowField = OutField;
			if ( _SeasonsStrength <= 0.0 || _SeasonSeaIceEnabled <= 0.5 )
			{
				return;
			}

			// Taken before any branch: derivatives inside divergent flow are undefined. Defer sqrt until plate noise actually runs.
			float2 ddxMapCoords = ddx( MapCoords );
			float2 ddyMapCoords = ddy( MapCoords );
			float EdgeWidth = max( _SeasonIceEdgeWidth, 0.0001 );

			// Conservative CPU-derived band with no ice source: the warm ocean returns before any field work. Skipped in the debug views so every stage stays inspectable.
			if ( _SeasonIceDebugView < 0.5 && MapCoords.y < _SeasonIceRejectNorthBelow && MapCoords.y > _SeasonIceRejectSouthAbove )
			{
				return;
			}

			// Single curve texture fetch & shared winter amount/fade math for both ice and snow fields.
			float4 CurveLines = PdxTex2D( SeasonCurveTexture, float2( MapCoords.x, 0.5 ) );
			SSeasonColdField Field = SeasonCalcColdFieldRaw( MapCoords, CurveLines.b, CurveLines.a );

			float CoastEdgeWidth = max( _SeasonIceCoastEdgeWidth, 0.0001 );
			bool CoastOn = _SeasonIceCoastStrength > 0.0 && _SeasonIceCoastReach > 0.0;
			SSeasonColdField SnowField = Field;
			if ( CoastOn )
			{
				SnowField._LineNorth = CurveLines.r + ( Field._LineNorth - CurveLines.b );
				SnowField._LineSouth = CurveLines.g + ( Field._LineSouth - CurveLines.a );
				float MaxCarve = max( _SeasonSnowCarveStrength, 0.0 );
				if ( SeasonCalcColdCoverage( SnowField, _SeasonIceCoastLead + MaxCarve + 0.0005, CoastEdgeWidth ) > 0.0 )
				{
					SeasonApplySnowCarve( SnowField, MapCoords, _SeasonSnowCarveStrength );
				}
			}
			OutField = Field;
			OutSnowField = SnowField;

			float MaxLineWobble = _SeasonIceLineNoiseAmplitude * 1.1;
			float MaxCold = SeasonCalcColdCoverage( Field, _SeasonIceMargin + MaxLineWobble, EdgeWidth );
			float MaxCoastCold = CoastOn ? SeasonCalcColdCoverage( SnowField, _SeasonIceCoastLead, CoastEdgeWidth ) : 0.0;
			// The smooth max between the two sources can lift their sum by a quarter of the blend width.
			float VisibleCoverage = 0.5 - SEASONS_ICE_SOURCE_BLEND * 0.25;
			if ( _SeasonIceDebugView < 0.5 && MaxCold + MaxCoastCold * _SeasonIceCoastStrength + _SeasonIceDepthNoise < VisibleCoverage )
			{
				return;
			}

			// Stage 1: fetch coast distance only when coast ice can actually contribute, then early-out open ocean before touching SeasonNoiseTexture or IceLaneDistanceTexture.
			float2 FieldUV = float2( MapCoords.x, 1.0 - MapCoords.y );
			float CoastFalloff = 0.0;
			if ( CoastOn && MaxCoastCold > 0.0 )
			{
				float CoastDistance = PdxTex2D( IceCoastDistanceTexture, FieldUV ).r;
				CoastFalloff = SeasonCalcCoastFalloff( CoastDistance );
			}
			if ( _SeasonIceDebugView < 0.5 && MaxCold + MaxCoastCold * CoastFalloff * _SeasonIceCoastStrength + _SeasonIceDepthNoise < VisibleCoverage )
			{
				return;
			}

			// Stage 2: fetch noise and compute pre-lane BaseCoverage; lanes can only decrease BaseCoverage, so early-out before fetching IceLaneDistanceTexture.
			float4 Noise = SeasonIceNoiseAt( MapCoords );
			float LineNoise = Noise.r * 2.0 - 1.0;
			float LaneWobble = Noise.g * 2.0 - 1.0;
			float SnowPatchMask = Noise.b;

			SSeasonColdField WobbleField = Field;
			WobbleField._Noise = LineNoise;
			WobbleField._Latitude = MapCoords.y + LineNoise * _SeasonIceLineNoiseAmplitude;
			float ColdCoverage = SeasonCalcColdCoverage( WobbleField, _SeasonIceMargin, EdgeWidth );
			DebugFieldValue = ColdCoverage;

			float CoastalIce = CoastFalloff * MaxCoastCold * _SeasonIceCoastStrength;
			float BaseCoverage = SeasonSmoothMax( ColdCoverage, CoastalIce, SEASONS_ICE_SOURCE_BLEND );

			// Below the freeze point by more than the plates can add, the water stays open whatever they do, with 10% headroom on the amplitude.
			float PlateReach = _SeasonIceDepthNoise * 1.1;
			if ( _SeasonIceDebugView < 0.5 && ( BaseCoverage <= 0.0 || BaseCoverage + PlateReach < 0.5 ) )
			{
				return;
			}

			// Stage 3: shipping channels carve only surviving ice candidates.
			bool LanesOn = _SeasonIceLaneCarveDepth > 0.0 && _SeasonIceLaneReach > 0.0;
			if ( LanesOn )
			{
				float LaneDistance = PdxTex2D( IceLaneDistanceTexture, FieldUV ).r * SEASONS_ICE_LANE_MAX_DISTANCE;
				BaseCoverage = SeasonApplyIceLaneCarve( BaseCoverage, LaneDistance, LaneWobble );

				if ( _SeasonIceDebugView < 0.5 && ( BaseCoverage <= 0.0 || BaseCoverage + PlateReach < 0.5 ) )
				{
					return;
				}
			}

			// The snow cover is a distance inside the ice edge, in world units: where it starts and how far further until solid.
			float WorldUnitsPerCoverage = max( _SeasonIceEdgeWidth * SEASONS_MAP_HEIGHT, 0.0001 ) / 1.5;
			float SmoothReach = ( BaseCoverage - 0.5 ) * WorldUnitsPerCoverage;
			float SnowSoftness = max( _SeasonIceSnowEdgeWidth, 0.0001 );
			float SnowThreshold = _SeasonIceSnowMargin;

			// The plates shape where the cover begins and fade as it deepens.
			float PlateFadeSpan = max( SnowThreshold + SnowSoftness, 0.0001 );
			float PlateShare = _SeasonIceSnowPlateInfluence * ( 1.0 - saturate( SmoothReach / PlateFadeSpan ) );

			// The plate noise is skipped once nothing downstream can see it: alpha band, lip band and snow all settled.
			float SnowPlateReach = PlateReach * abs( _SeasonIceSnowPlateInfluence ) * WorldUnitsPerCoverage;
			float InteriorSaturation = 0.5 + max( _SeasonIceLipWidth, _SeasonIceLipLineWidth );
			bool SnowSettled = SmoothReach - SnowPlateReach >= SnowThreshold + SnowSoftness;
			if ( _SeasonIceDebugView < 0.5 && SnowSettled && BaseCoverage - PlateReach >= InteriorSaturation )
			{
				IceCoverage = BaseCoverage;
				IceSnowCoverage = smoothstep( SnowThreshold, SnowThreshold + SnowSoftness, SmoothReach );
			}
			else
			{
				float FootprintUV = sqrt( max( dot( ddxMapCoords, ddxMapCoords ), dot( ddyMapCoords, ddyMapCoords ) ) );
				float EdgeNoise = SeasonCalcPlateNoise( MapCoords, _SeasonIceNoiseScale, _SeasonIceNoiseOctaves, FootprintUV );
				DebugPlateNoise = EdgeNoise * 0.5 + 0.5;

				// The plate view debugs the two noise layers together: the latitude mask with its plates, before the coastal source and the lane carve join.
				if ( _SeasonIceDebugView > 1.5 && _SeasonIceDebugView < 2.5 )
				{
					DebugFieldValue = ColdCoverage + EdgeNoise * _SeasonIceDepthNoise;
				}

				IceCoverage = BaseCoverage + EdgeNoise * _SeasonIceDepthNoise;
				float SnowReach = SmoothReach + EdgeNoise * _SeasonIceDepthNoise * PlateShare * WorldUnitsPerCoverage;
				IceSnowCoverage = smoothstep( SnowThreshold, SnowThreshold + SnowSoftness, SnowReach );
			}

			// Applied to the finished cover so it can only thin it: multiplying leaves zero at zero, so the edge stays where the band put it.
			if ( IceSnowCoverage > 0.0 && _SeasonIceSnowPatchStrength > 0.0 )
			{
				IceSnowCoverage *= 1.0 - SnowPatchMask * _SeasonIceSnowPatchStrength;
			}
		}
	]]
}
