from rest_framework import serializers
from .models import Item
from django.contrib.auth.models import User


class ItemSerializer(serializers.ModelSerializer):
    discharge_date = serializers.DateField(required=True)

    class Meta:
        model = Item
        fields = ["id", "patient_name", "patient_age", "discharge_date"]

    def validate_patient_name(self, value):
        if not value or not value.strip():
            raise serializers.ValidationError("Patient name cannot be empty.")
        if len(value.strip()) < 2:
            raise serializers.ValidationError("Patient name should be at least 2 characters long.")
        return value.strip()

    def validate_patient_age(self, value):
        if value is None:
            raise serializers.ValidationError("Patient age is required.")
        if value <= 0:
            raise serializers.ValidationError("Patient age must be a positive integer.")
        if value > 120:
            raise serializers.ValidationError("Patient age must be 120 or less.")
        return value

    def validate_discharge_date(self, value):
        from datetime import date
        if value is None:
            raise serializers.ValidationError("Discharge date is required.")
        if value < date.today():
            raise serializers.ValidationError("Discharge date cannot be in the past.")
        return value

# Serializer for user registration
# This serializer will be used to create new users when they register on the platform. It includes fields for username, password, and email. The create method is overridden to use Django's built-in create_user method, which handles password hashing and user creation properly.
class RegisterSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ['username', 'password', 'email']

    def create(self, validated_data):
        user = User.objects.create_user(
            username=validated_data['username'],
            password=validated_data['password'],
            email=validated_data.get('email', '')
        )
        return user