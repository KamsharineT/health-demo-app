from django.db import models

class Item(models.Model):
    name = models.CharField(max_length=100)
    created_at = models.DateTimeField(auto_now_add=True)

     # New patient fields
    patient_name = models.CharField(max_length=100)
    patient_age = models.PositiveIntegerField()
    discharge_date = models.DateField(null=True, blank=True)  # optional date

    def __str__(self):
        return f"{self.name} - {self.patient_name}"