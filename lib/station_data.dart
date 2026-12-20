import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/services.dart';

/// Locations come from UPM's official building directory and student reports.
/// Never interpret a building coordinate as a verified dispenser coordinate.
class Station {
  final String id,title,area,description,locationStatus;
  final double? latitude,longitude;
  final bool reported;
  final String? source;

  const Station({required this.id,required this.title,required this.area,
    required this.description,required this.locationStatus,required this.reported,
    this.latitude,this.longitude,this.source});

  bool get hasCoordinates=>latitude!=null&&longitude!=null;
  bool get exact=>locationStatus=='verified';
  String get statusLabel=>!reported?'Refill station not confirmed':
    !hasCoordinates?'Coordinates pending':
    exact?'Verified station location':'Approximate building location';

  factory Station.fromJson(Map<String,dynamic> data){
    final lat=(data['latitude'] as num?)?.toDouble();
    final lon=(data['longitude'] as num?)?.toDouble();
    if((lat==null)!=(lon==null)||lat!=null&&lon!=null&&
        (!lat.isFinite||!lon.isFinite||lat.abs()>90||lon.abs()>180)){
      throw const FormatException('Invalid station coordinates');
    }
    return Station(
      id:data['id'] as String,title:data['title'] as String,area:data['area'] as String,
      description:data['description'] as String,locationStatus:data['locationStatus'] as String,
      reported:data['reported'] as bool,latitude:lat,longitude:lon,source:data['source'] as String?,
    );
  }

  /// Straight-line distance to the known building point, not a walking route.
  double? distanceFrom(double lat,double lon){
    if(!hasCoordinates)return null;
    const r=6371000.0;
    double rad(double deg)=>deg*math.pi/180;
    final a=math.pow(math.sin(rad(latitude!-lat)/2),2)+
      math.cos(rad(lat))*math.cos(rad(latitude!))*math.pow(math.sin(rad(longitude!-lon)/2),2);
    return 2.0*r*math.asin(math.sqrt(a.clamp(0.0,1.0)));
  }

  /// Maps URLs open Google's map application or browser; no route API is used.
  Uri? get directionsUri=>hasCoordinates?Uri.https('www.google.com','/maps/dir/',
    {'api':'1','destination':'$latitude,$longitude','travelmode':'walking'}):null;
  Uri get mapsUri=>hasCoordinates
    ?Uri.https('www.google.com','/maps/search/',{'api':'1','query':'$latitude,$longitude'})
    :Uri.https('www.google.com','/maps/search/',{'api':'1','query':'$title, $area, Universiti Putra Malaysia Serdang'});
}

Future<List<Station>> loadStations() async {
  final data=jsonDecode(await rootBundle.loadString('assets/upm_water_stations.json')) as List;
  return data.map((item)=>Station.fromJson(Map<String,dynamic>.from(item as Map))).toList();
}

List<Station> filterStations(List<Station> stations,String query,String area){
  final q=query.toLowerCase().trim().replaceAll('é','e');
  return stations.where((s){
    final haystack='${s.title} ${s.area} ${s.area=='FSKTM'?'faculty computer science information technology': 'kolej canselor chancellor college'}'
      .toLowerCase().replaceAll('é','e');
    return (area=='All'||s.area==area)&&q.split(RegExp(r'\s+')).every(haystack.contains);
  }).toList();
}

String formatStationDistance(double meters)=>meters<1000
  ?'${(meters/10).round()*10} m'
  :'${(meters/1000).toStringAsFixed(1)} km';
