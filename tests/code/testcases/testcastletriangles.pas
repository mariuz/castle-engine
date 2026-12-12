// -*- compile-command: "./test_single_testcase.sh TTestCastleTriangles" -*-
{
  Copyright 2012-2021 Michalis Kamburelis.

  This file is part of "Castle Game Engine".

  "Castle Game Engine" is free software; see the file COPYING.md,
  included in this distribution, for details about the copyright.

  "Castle Game Engine" is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.

  ----------------------------------------------------------------------------
}

{ Test CastleTriangles unit. }
unit TestCastleTriangles;

interface

uses
  Classes, SysUtils, CastleTester;

type
  TTestCastleTriangles = class(TCastleTestCase)
  published
    procedure TestIsValid;
    procedure TestTangentHandedness;
  end;

implementation

uses CastleVectors, CastleTriangles;

procedure TTestCastleTriangles.TestIsValid;
var
  T: TTriangle3;
begin
  { easy test }
  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(0, 10, 0);
  AssertTrue('10', T.IsValid);

  { 3 colinear (or almost colinear) points }

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(5, 0, 0);
  AssertFalse('20', T.IsValid);

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(5, 1, 0);
  AssertTrue('21', T.IsValid);

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(5, 0.000001, 0);
  AssertTrue('22', T.IsValid);

  // same triangle as above, but different order
  T[0] := Vector3(5, 0.000001, 0);
  T[1] := Vector3(0, 0, 0);
  T[2] := Vector3(10, 0, 0);
  AssertTrue('23', T.IsValid);

  // same triangle as above, but different order
  T[0] := Vector3(10, 0, 0);
  T[1] := Vector3(5, 0.000001, 0);
  T[2] := Vector3(0, 0, 0);
  AssertTrue('24', T.IsValid);

  { 3 points not only colinear, but also 2 points over each other }

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 0, 0);
  AssertFalse('30', T.IsValid);

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 1, 0);
  AssertTrue('31', T.IsValid);

  T[0] := Vector3(0, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 0.00000001, 0);
  AssertTrue('32', T.IsValid);

  { 3 points not only colinear, but also 3 points over each other }

  T[0] := Vector3(10, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 0, 0);
  AssertFalse('40', T.IsValid);

  T[0] := Vector3(10, 0, 0);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 0.00000001, 0);
  AssertFalse('41', T.IsValid);

  T[0] := Vector3(10, 0, 0.00000001);
  T[1] := Vector3(10, 0, 0);
  T[2] := Vector3(10, 0.00000001, 0);
  AssertTrue('42', T.IsValid);
end;

procedure TTestCastleTriangles.TestTangentHandedness;

  { The bitangent, calculated like shaders do it, must point
    where the texture T coordinate grows. }
  procedure TestOne(const Coord: TTriangle3; const TexCoord: TTriangle2;
    const ExpectedTDirection: TVector3; const ExpectedW: Single);
  var
    Normal, TDirection, Bitangent: TVector3;
    Tangent: TVector4;
    SwappedCoord: TTriangle3;
    SwappedTexCoord: TTriangle2;
  begin
    Normal := Coord.Normal;
    SwappedCoord := Coord;
    SwappedTexCoord := TexCoord;
    AssertTrue(CalculateTangent(true, Tangent, SwappedCoord, SwappedTexCoord));
    TDirection := TriangleTexCoordTDirection(Coord, TexCoord);
    AssertVectorEquals(ExpectedTDirection, TDirection.Normalize);
    { vertexes swapped by CalculateTangent do not matter }
    AssertVectorEquals(TDirection, TriangleTexCoordTDirection(SwappedCoord, SwappedTexCoord));
    Tangent.W := TangentHandedness(Normal, Tangent.XYZ, TDirection);
    AssertSameValue(ExpectedW, Tangent.W);
    Bitangent := TVector3.CrossProduct(Normal, Tangent.XYZ) * Tangent.W;
    AssertVectorEquals(ExpectedTDirection, Bitangent);
  end;

var
  Coord: TTriangle3;
begin
  Coord := Triangle3(Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(0, 2, 0));
  { normal }
  TestOne(Coord, Triangle2(Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)), Vector3(0, 1, 0), 1);
  { mirrored along S }
  TestOne(Coord, Triangle2(Vector2(1, 0), Vector2(0, 0), Vector2(1, 1)), Vector3(0, 1, 0), -1);
  { mirrored along T }
  TestOne(Coord, Triangle2(Vector2(0, 1), Vector2(1, 1), Vector2(0, 0)), Vector3(0, -1, 0), -1);
  { mirrored along both: just rotated }
  TestOne(Coord, Triangle2(Vector2(1, 1), Vector2(0, 1), Vector2(1, 0)), Vector3(0, -1, 0), 1);

  { degenerate texture coordinates }
  AssertTrue(TriangleTexCoordTDirection(Coord,
    Triangle2(Vector2(0, 0), Vector2(1, 1), Vector2(2, 2))).IsZero);
  AssertSameValue(1, TangentHandedness(Vector3(0, 0, 1), Vector3(1, 0, 0), TVector3.Zero));
end;

initialization
  RegisterTest(TTestCastleTriangles);
end.
