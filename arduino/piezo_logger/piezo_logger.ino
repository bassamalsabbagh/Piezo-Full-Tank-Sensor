void setup() {
  Serial.begin(115200);
}

void loop() {
  int reading = analogRead(A0);
  Serial.println(reading);
}
